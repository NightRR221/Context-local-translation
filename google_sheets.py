"""Google Sheets desktop OAuth and worksheet import/export. Credentials stay in memory."""
import base64
import hashlib
import json
import re
import secrets
import threading
import time
import urllib.error
import urllib.parse
import urllib.request
import webbrowser
from http.server import BaseHTTPRequestHandler, HTTPServer

ROOT = "https://sheets.googleapis.com/v4/spreadsheets/"
TOKEN = "https://oauth2.googleapis.com/token"
sessions = {}


class NoRedirect(urllib.request.HTTPRedirectHandler):
    def redirect_request(self, *args):
        return None


def request(url, *, token=None, payload=None, form=None):
    headers = {}
    body = None
    if token:
        headers["Authorization"] = "Bearer " + token
    if form is not None:
        body = urllib.parse.urlencode(form).encode()
    if payload is not None:
        headers["Content-Type"] = "application/json"
        body = json.dumps(payload).encode()
    try:
        with urllib.request.build_opener(NoRedirect()).open(urllib.request.Request(url, body, headers), timeout=45) as res:
            return json.load(res)
    except urllib.error.HTTPError as exc:
        hints = {400:"Проверьте настройки Google Cloud и выбранный лист.",401:"Войдите снова.",
                 403:"Проверьте права на таблицу и включение Google Sheets API.",
                 404:"Проверьте ссылку и доступ к таблице.",429:"Повторите позже."}
        raise ValueError(f"Google HTTP {exc.code}. " + hints.get(exc.code,"Повторите запрос.")) from exc
    except OSError as exc:
        raise ValueError("Нет соединения с Google.") from exc


def authorize(config):
    client = config.get("installed", {})
    if not client.get("client_id") or not client.get("client_secret"):
        raise ValueError("Выберите OAuth JSON для приложения типа Desktop app.")
    client = {k:client[k] for k in ("client_id","client_secret")}
    state = secrets.token_urlsafe(32)
    verifier = secrets.token_urlsafe(54)
    challenge = base64.urlsafe_b64encode(hashlib.sha256(verifier.encode()).digest()).decode().rstrip("=")
    result = {}
    class Callback(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass
        def do_GET(self):
            path = urllib.parse.urlsplit(self.path)
            q = urllib.parse.parse_qs(path.query)
            if path.path != "/callback" or q.get("state") != [state]:
                self.send_error(400)
                return
            result.update(q)
            self.send_response(200)
            self.send_header("Content-Type","text/plain; charset=utf-8")
            self.end_headers()
            self.wfile.write("Вернитесь в приложение «Контекст».".encode())

    with HTTPServer(("127.0.0.1",0), Callback) as callback:
        callback.timeout = 1
        redirect = f"http://127.0.0.1:{callback.server_port}/callback"
        auth = dict(client_id=client["client_id"], redirect_uri=redirect, response_type="code",
                    scope="https://www.googleapis.com/auth/spreadsheets", state=state,
                    code_challenge=challenge, code_challenge_method="S256", access_type="offline", prompt="consent")
        webbrowser.open("https://accounts.google.com/o/oauth2/v2/auth?" + urllib.parse.urlencode(auth))
        deadline = time.monotonic() + 180
        while not result and time.monotonic() < deadline:
            callback.handle_request()
    if not result.get("code"):
        raise ValueError("Вход Google отменён или истекло время ожидания.")
    tokens = request(TOKEN, form=dict(client, grant_type="authorization_code",code=result["code"][0],
                                      redirect_uri=redirect,code_verifier=verifier))
    handle = secrets.token_urlsafe(32)
    sessions[handle] = dict(client=client,tokens=tokens,expires=time.monotonic()+tokens["expires_in"],
                            documents={},lock=threading.Lock())
    return {"session":handle}


def read_grid(url, sid, token):
    fields = "sheets(properties(title,gridProperties(columnCount)),data(rowData(values(userEnteredValue,formattedValue))))"
    reply = request(url+":getByDataFilter?fields="+urllib.parse.quote(fields),token=token,
                    payload={"dataFilters":[{"gridRange":{"sheetId":sid}}],"includeGridData":True})
    sheet = reply["sheets"][0]
    grid = [r.get("values",[]) for r in (sheet.get("data") or [{}])[0].get("rowData",[])]
    while grid and not any(c.get("userEnteredValue") or c.get("formattedValue") for c in grid[-1]):
        grid.pop()
    width = max((len(r) for r in grid),default=0)
    if not (2 <= len(grid) <= 1001 and 1 <= width <= 80):
        raise ValueError("Выберите лист с заголовком, 1–1000 строками данных и до 80 столбцов.")
    values, mask = [], []
    for row in grid:
        values.append([cell.get("formattedValue","") for cell in row]+[""]*(width-len(row)))
        mask.append([i for i,c in enumerate(row) if any(x.isalpha() for x in c.get("userEnteredValue",{}).get("stringValue",""))])
    return sheet["properties"], values, mask, hashlib.sha256(json.dumps(grid,sort_keys=True).encode()).digest()


def route(action, p):
    if action == "auth":
        return authorize(p["config"])
    session = sessions.get(p.get("session"))
    if not session:
        raise ValueError("Откройте Google Таблицы и выполните вход.")
    with session["lock"]:
        if time.monotonic()+60 >= session["expires"]:
            old = session["tokens"]
            if not old.get("refresh_token"):
                sessions.pop(p["session"],None)
                raise ValueError("Сеанс Google истёк. Войдите снова.")
            new = request(TOKEN,form=dict(session["client"],grant_type="refresh_token",refresh_token=old["refresh_token"]))
            old.update(new)
            session["expires"] = time.monotonic()+new["expires_in"]
        token = session["tokens"]["access_token"]
        match = re.fullmatch(r"https://docs\.google\.com/spreadsheets/d/([\w-]+)(?:[/?#].*)?",p["link"].strip())
        if not match:
            raise ValueError("Вставьте ссылку на таблицу с docs.google.com/spreadsheets/d/.")
        url = ROOT + match[1]
        if action == "list":
            reply = request(url+"?fields=sheets(properties(sheetId,title,sheetType))",token=token)
            return {"sheets":[s["properties"] for s in reply["sheets"] if s["properties"].get("sheetType","GRID")=="GRID"]}
        sid = int(p["sheetId"])
        props,values,mask,digest = read_grid(url,sid,token)
        if action == "open":
            doc = secrets.token_urlsafe(18)
            session["documents"] = {doc:(url,sid,digest)}
            return {"document":doc,"name":props["title"],"headers":values[0],"rows":values[1:],"textColumns":mask}
        if action != "save" or session["documents"].get(p["document"]) != (url,sid,digest):
            raise ValueError("Данные исходного листа изменились. Откройте его заново перед записью.")
        width = len(values[0])
        # Stable destination for retries of the same export; Google rejects a duplicate ID atomically.
        fingerprint = hashlib.sha256(json.dumps([p["document"],p["changes"],p["mirror"],p["to"]]).encode()).hexdigest()
        dest = int(fingerprint[:8],16) % 2147483646 + 1
        title = props["title"][:62] + " — " + p["to"][:12] + " " + fingerprint[:8]
        requests = [{"duplicateSheet":{"sourceSheetId":sid,"newSheetId":dest,"newSheetName":title}}]
        if not p["mirror"] and props["gridProperties"]["columnCount"] <= width:
            requests.append({"appendDimension":{"sheetId":dest,"dimension":"COLUMNS","length":1}})
        pending = {}
        for r,c,text in p["changes"]:
            if (type(r)!=int or type(c)!=int or not isinstance(text,str) or not 0<=r<len(values)
                    or (c not in mask[r] if p["mirror"] else c!=width)):
                raise ValueError("Некорректные координаты перевода.")
            pending.setdefault(r,{})[c]=text
        for r, cells in pending.items():
            for c,text in cells.items():
                requests.append({"updateCells":{"start":{"sheetId":dest,"rowIndex":r,"columnIndex":c},
                    "rows":[{"values":[{"userEnteredValue":{"stringValue":text}}]}],"fields":"userEnteredValue"}})
        # A retry after a lost response should return the existing copy.
        def already_saved():
            fields = "?fields=sheets(properties(sheetId,title))"
            reply = request(url+fields, token=token)
            return any(sh["properties"] == {"sheetId":dest,"title":title} for sh in reply["sheets"])

        if not already_saved():
            try:
                request(url+":batchUpdate",token=token,payload={"requests":requests})
            except ValueError:
                if not already_saved():
                    raise
        return {"title":title,"link":"https://docs.google.com/spreadsheets/d/"+match[1]+"/edit#gid="+str(dest)}
