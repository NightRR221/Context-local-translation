from concurrent.futures import Future
import threading
import ctypes
import hashlib
import json
import os
from urllib.parse import urlsplit
import sqlite3
import uuid
from contextlib import contextmanager
from pathlib import Path


def migrate_gateway(db):
    secret = setting(db, "AI Gateway")
    if not secret:
        return
    # Only private distributions upgrading the original preset supply its address.
    preset = Path(__file__).with_name("legacy-gateway.local")
    if not preset.is_file():
        return
    base = preset.read_text("utf-8").strip()
    # Claim the old entry once; removal and transfer commit together.
    if not db.execute("DELETE FROM settings WHERE name=? AND value=?", ("AI Gateway", secret)).rowcount:
        return
    custom = "Другой API"
    if setting(db, custom) or setting(db, "customBase") or os.getenv("CUSTOM_API_BASE"):
        db.execute("INSERT INTO sources VALUES (?,?,?,?)",
                   ("source:" + uuid.uuid4().hex, "Другой API · " + urlsplit(base).netloc,
                    base, secret))
    else:
        put(db, custom, secret)
        put(db, "customBase", base)


@contextmanager
def database():
    if os.name == "nt":
        folder = Path(os.environ["LOCALAPPDATA"]) / "ContextTable"
    else:
        folder = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "ContextTable"
    folder.mkdir(parents=True, exist_ok=True, mode=0o700)
    path = folder / "workspace.sqlite"
    if os.name != "nt":
        folder.chmod(0o700)
        fd = os.open(path, os.O_RDWR | os.O_CREAT, 0o600)
        try:
            os.fchmod(fd, 0o600)
        finally:
            os.close(fd)
    db = sqlite3.connect(path)
    db.execute("PRAGMA foreign_keys=ON")
    db.execute("PRAGMA secure_delete=ON")
    try:
        with db:
            db.execute("CREATE TABLE IF NOT EXISTS settings (name TEXT PRIMARY KEY, value)")
            db.execute("CREATE TABLE IF NOT EXISTS translations (id TEXT PRIMARY KEY, text TEXT)")
            db.execute("CREATE TABLE IF NOT EXISTS sources (id TEXT PRIMARY KEY, name TEXT NOT NULL, base TEXT NOT NULL, secret BLOB)")
            db.execute("""CREATE TABLE IF NOT EXISTS api_log (
                id INTEGER PRIMARY KEY, ended_at INTEGER NOT NULL, source TEXT NOT NULL,
                model TEXT NOT NULL, input_tokens INTEGER, output_tokens INTEGER,
                total_tokens INTEGER, status TEXT NOT NULL)""")
            if "provider_id" not in {row[1] for row in db.execute("PRAGMA table_info(api_log)")}:
                db.execute("BEGIN IMMEDIATE")
                if "provider_id" not in {row[1] for row in db.execute("PRAGMA table_info(api_log)")}:
                    db.execute("ALTER TABLE api_log ADD COLUMN provider_id TEXT")
                db.commit()
            db.execute("""CREATE TABLE IF NOT EXISTS local_performance (
                log_id INTEGER PRIMARY KEY REFERENCES api_log(id) ON DELETE CASCADE,
                total_ns INTEGER, load_ns INTEGER, prompt_ns INTEGER, generation_ns INTEGER)""")
            migrate_gateway(db)
            yield db
    finally:
        db.close()


def setting(db, name, default=None):
    row = db.execute("SELECT value FROM settings WHERE name=?", (name,)).fetchone()
    return row[0] if row else default


def put(db, name, value):
    db.execute("INSERT OR REPLACE INTO settings VALUES (?,?)", (name, value))


def protect(data, decrypt=False):
    if os.name != "nt":
        # The Linux database is private to the OS user (0700 directory, 0600 file).
        return data
    class Blob(ctypes.Structure):
        _fields_ = [("size", ctypes.c_uint32), ("data", ctypes.c_void_p)]
    buffer = ctypes.create_string_buffer(data)
    source = Blob(len(data), ctypes.addressof(buffer))
    target = Blob()
    api = ctypes.windll.crypt32
    operation = api.CryptUnprotectData if decrypt else api.CryptProtectData
    if not operation(ctypes.byref(source), None, None, None, None, 1, ctypes.byref(target)):
        raise ValueError("Windows не удалось открыть или сохранить ключ.")
    try:
        return ctypes.string_at(target.data, target.size)
    finally:
        ctypes.windll.kernel32.LocalFree(ctypes.c_void_p(target.data))


def record_usage(provider, model, response, status):
    import time
    data = response if isinstance(response, dict) else {}
    usage = data.get("usage")
    usage = usage if isinstance(usage, dict) else {}

    def count(value):
        return value if type(value) is int and 0 <= value < 2**63 else None

    if provider == "Ollama":
        incoming = count(data.get("prompt_eval_count"))
        outgoing = count(data.get("eval_count"))
    else:
        incoming = count(usage.get("prompt_tokens", usage.get("input_tokens")))
        outgoing = count(usage.get("completion_tokens", usage.get("output_tokens")))
    total = count(usage.get("total_tokens"))
    if total is None and incoming is not None and outgoing is not None:
        total = count(incoming + outgoing)
    actual_model = data.get("model")
    with database() as db:
        source = db.execute("SELECT name FROM sources WHERE id=?", (provider,)).fetchone()
        label = source[0] if source else provider
        if provider == "Другой API":
            base = setting(db, "customBase", os.getenv("CUSTOM_API_BASE", ""))
            label = setting(db, "customName") or urlsplit(base).hostname or provider
        event = db.execute("""INSERT INTO api_log
            (ended_at, provider_id, source, model, input_tokens, output_tokens, total_tokens, status)
            VALUES (?,?,?,?,?,?,?,?)""", (int(time.time()), provider, label,
            actual_model if isinstance(actual_model, str) and actual_model else model,
            incoming, outgoing, total, status))
        if provider == "Ollama":
            timings = [count(data.get(field)) for field in
                       ("total_duration", "load_duration", "prompt_eval_duration", "eval_duration")]
            db.execute("""INSERT INTO local_performance
                (log_id,total_ns,load_ns,prompt_ns,generation_ns) VALUES (?,?,?,?,?)""",
                (event.lastrowid, *timings))


def log_filter(p):
    scope = p.get("scope", "local" if p.get("local") is True else "all")
    if scope not in ("all", "local", "api"):
        raise ValueError("Неизвестный фильтр истории.")
    return scope


# Older logs only stored the display name. New records identify the provider
# independently of the name the user gave their connection.
API_LOG_CONDITION = "COALESCE(provider_id, source) <> 'Ollama' AND id NOT IN (SELECT log_id FROM local_performance)"


def usage_page(before=None, local=False, scope=None):
    with database() as db:
        db.row_factory = sqlite3.Row
        sql = "SELECT * FROM api_log"
        if scope == "local" or local:
            sql += " JOIN local_performance ON log_id=id"
        clauses = [API_LOG_CONDITION] if scope == "api" else []
        params = ()
        if before is not None:
            clauses.append("id < ?")
            params = (int(before),)
        if clauses:
            sql += " WHERE " + " AND ".join(clauses)
        rows = db.execute(sql + " ORDER BY id DESC LIMIT 51", params).fetchall()
        return {"rows": [dict(row) for row in rows[:50]], "more": len(rows) > 50}


_pending_lock = threading.Lock()
_pending_translations = {}


def cached_translate(p, translate, base):
    fields = [1, base, *[p[k] for k in ("provider","model","from","to","text","context")]]
    if p.get("prompt", "").strip():
        fields.extend(["user-brief-v2", p["prompt"].strip()])
    digest = hashlib.sha256(json.dumps(fields, ensure_ascii=False).encode()).hexdigest()
    # Register a cache miss before another agent can start the same request.
    with _pending_lock:
        with database() as db:
            enabled = setting(db, "cache", 1)
            epoch = setting(db, "epoch", 0)
            if enabled:
                row = db.execute("SELECT text FROM translations WHERE id=?", (digest,)).fetchone()
                if row:
                    return row[0]
        if enabled:
            key = (epoch, digest)
            flight = _pending_translations.get(key)
            owner = flight is None
            if owner:
                flight = Future()
                _pending_translations[key] = flight

    if not enabled:
        return translate(p)
    if not owner:
        return flight.result()
    try:
        text = translate(p)
        if text:
            with database() as db:
                db.execute("BEGIN IMMEDIATE")
                if setting(db, "epoch", 0) == epoch and setting(db, "cache", 1):
                    db.execute("INSERT OR REPLACE INTO translations VALUES (?,?)", (digest, text))
        flight.set_result(text)
        return text
    except BaseException as error:
        flight.set_exception(error)
        raise
    finally:
        with _pending_lock:
            _pending_translations.pop(key, None)
