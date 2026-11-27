"""Disk-backed import and export for multi-gigabyte local tables."""
import csv
import copy
import json
import posixpath
import re
import shutil
import sqlite3
import uuid
from contextlib import closing
from pathlib import Path
from xml.etree import ElementTree as ET
from xml.sax import make_parser
from xml.sax.saxutils import XMLGenerator
from xml.sax.handler import ContentHandler, feature_external_ges
from zipfile import ZipFile

from openpyxl.utils.cell import column_index_from_string, get_column_letter

MAX_EXPANDED = 20_000_000_000


def connect(path):
    return sqlite3.connect(path.with_suffix(".bulk").as_uri() + "?mode=rw", uri=True)


def csv_options(stream):
    try:
        dialect = csv.Sniffer().sniff(stream.read(8192), delimiters=",;\t")
    except csv.Error:
        dialect = csv.excel
    stream.seek(0)
    return dict(delimiter=dialect.delimiter, quotechar=dialect.quotechar,
                doublequote=dialect.doublequote, skipinitialspace=dialect.skipinitialspace)


def csv_lines(stream):
    # One valid row cannot exceed the column count times the parser field limit
    # plus quoting. Bound readline so a damaged multi-GB file cannot exhaust RAM.
    maximum = 512 * (2 * csv.field_size_limit() + 3) + 2
    while True:
        line = stream.readline(maximum + 1)
        if not line:
            return
        if len(line) > maximum:
            raise ValueError("Слишком длинная строка CSV.")
        yield line


def text_value(value):
    return bool(value and any(c.isalpha() for c in value) and not re.fullmatch(
        r"[+-]?(?:\d+(?:[.,]\d*)?|[.,]\d+)[eE][+-]?\d+", value.strip()))


def csv_columns(row):
    return [i for i, value in enumerate(row)
            if not value.lstrip().startswith(("=", "@")) and text_value(value)]


def sheet_paths(book):
    def metadata(name):
        if book.getinfo(name).file_size > 8_000_000:
            raise ValueError("Слишком большой служебный XML книги.")
        return ET.fromstring(book.read(name))
    rels = metadata("xl/_rels/workbook.xml.rels")
    paths = {r.get("Id"): (r.get("Type", ""), posixpath.normpath(posixpath.join(
        "xl", r.get("Target", ""))).lstrip("/")) for r in rels if r.get("TargetMode") != "External"}
    shared = next((p for t, p in paths.values() if t.endswith("/sharedStrings")), None)
    for sheet in metadata("xl/workbook.xml").findall("./{*}sheets/{*}sheet"):
        rel = next((v for k, v in sheet.attrib.items() if k.endswith("}id")), None)
        if rel in paths and paths[rel][0].endswith("/worksheet"):
            return paths[rel][1], shared
    raise ValueError("В книге нет рабочего листа.")


def shared_strings(book, name, db):
    if not name:
        return
    with book.open(name) as source:
        events = ET.iterparse(source, events=("start", "end"))
        _, root = next(events)
        index = 0
        for event, elem in events:
            if event == "end" and elem.tag.endswith("}si"):
                text = "".join(t.text or "" for t in elem.iterfind(".//{*}t"))
                db.execute("INSERT INTO strings VALUES (?,?)", (index, text))
                index += 1
                root.clear()


def sheet_rows(book, name, db, check):
    with book.open(name) as stream:
        parent = None
        n = 0
        for event, elem in ET.iterparse(stream, events=("start", "end")):
            if event == "start" and elem.tag.endswith("}sheetData"):
                parent = elem
            if event != "end":
                continue
            if elem.tag.endswith("}sheetData"):
                break
            if parent is None or not elem.tag.endswith("}row"):
                continue
            number = int(elem.get("r", n + 1))
            check(number, 1, True)
            if number <= n:
                raise ValueError("Нарушен порядок строк листа.")
            while n + 1 < number:
                n += 1
                yield [], []
            values, cols = [], []
            for cell in elem.findall("{*}c"):
                address = cell.get("r")
                c = column_index_from_string(re.match(r"[A-Za-z]+", address)[0]) - 1 if address else len(values)
                check(number, c + 1, True)
                if c < len(values):
                    raise ValueError("Нарушен порядок ячеек.")
                kind = cell.get("t", "n")
                formula = cell.find("{*}f")
                value = cell.findtext("{*}v", "")
                if formula is not None:
                    value = "=" + (formula.text or "")
                elif kind == "s":
                    found = db.execute("SELECT text FROM strings WHERE id=?", (int(value),)).fetchone()
                    if not found:
                        raise ValueError("Не найдена строка XLSX.")
                    value = found[0]
                elif kind == "inlineStr":
                    value = "".join(t.text or "" for t in cell.iterfind(".//{*}t"))
                if formula is None and kind in ("inlineStr", "s", "str") and text_value(value):
                    cols.append(c)
                values.extend([""] * (c - len(values)))
                values.append(value)
            n = number
            parent.clear()
            yield values, cols


def index(path, check):
    with closing(sqlite3.connect(path.with_suffix(".bulk"))) as db, db:
        db.executescript("""
            CREATE TABLE cells(n INTEGER PRIMARY KEY, offset TEXT, payload TEXT);
            CREATE TABLE strings(id INTEGER PRIMARY KEY, text TEXT);
            CREATE TABLE edits(epoch INTEGER, r INTEGER, c INTEGER, text TEXT, PRIMARY KEY(epoch,r,c));
            CREATE TABLE info(data TEXT);
        """)
        height = width = 0
        headers, header_cols = [], []
        meta = {}
        def add(row, cols, offset=None):
            nonlocal height, width, headers, header_cols
            height += 1
            width = max(width, len(row))
            check(height, width, True)
            if height == 1:
                headers, header_cols = row, cols
            else:
                db.execute("INSERT INTO cells VALUES (?,?,?)", (height-2,
                           str(offset) if offset is not None else None,
                           None if offset is not None else json.dumps([row, cols], ensure_ascii=False)))
        if path.suffix == ".csv":
            with path.open(encoding="utf-8-sig", newline="") as stream:
                meta["csv"] = csv_options(stream)
                reader = csv.reader(csv_lines(stream), **meta["csv"])
                while True:
                    offset = stream.tell()
                    row = next(reader, None)
                    if row is None:
                        break
                    add(row, csv_columns(row) if not height else [], offset)
        else:
            with ZipFile(path) as book:
                if sum(i.file_size for i in book.infolist()) > MAX_EXPANDED:
                    raise ValueError("Размер распакованной книги превышает 20 ГБ.")
                sheet, shared = sheet_paths(book)
                meta["sheet"] = sheet
                shared_strings(book, shared, db)
                for row, cols in sheet_rows(book, sheet, db, check):
                    add(row, cols)
        if height < 2 or not headers:
            raise ValueError("Нужны заголовки и хотя бы одна строка данных.")
        meta.update(width=width, height=height)
        db.execute("INSERT INTO info VALUES (?)", (json.dumps(meta),))
    return dict(document=path.name, diskMode=True, previewDisabled=True,
                headers=headers + [""]*(width-len(headers)), rows=[], rowCount=height-1,
                textColumns=[header_cols])


def row_at(path, index):
    with closing(connect(path)) as db:
        meta = json.loads(db.execute("SELECT data FROM info").fetchone()[0])
        record = db.execute("SELECT offset,payload FROM cells WHERE n=?", (index,)).fetchone()
    if not record:
        raise ValueError("Строка не найдена.")
    if record[0] is None:
        values, columns = json.loads(record[1])
    else:
        with path.open(encoding="utf-8-sig", newline="") as stream:
            stream.seek(int(record[0]))
            values = next(csv.reader(csv_lines(stream), **meta["csv"]))
        columns = csv_columns(values)
    return dict(values=values + [""]*(meta["width"]-len(values)), columns=columns)


def edit(path, p):
    r, c, epoch, text = (p[k] for k in ("r","c","epoch","text"))
    if not all(type(v) is int for v in (r,c,epoch)) or not isinstance(text,str):
        raise ValueError("Некорректная ячейка.")
    with closing(connect(path)) as db, db:
        meta = json.loads(db.execute("SELECT data FROM info").fetchone()[0])
        if not 0 <= r < meta["height"] or not -1 <= c < meta["width"]:
            raise ValueError("Некорректная ячейка.")
        db.execute("INSERT OR REPLACE INTO edits VALUES (?,?,?,?)",(epoch,r,c,text))
        db.execute("DELETE FROM edits WHERE epoch < ?",(epoch,))
    return {}


def changes(db, epoch, r):
    return dict(db.execute("SELECT c,text FROM edits WHERE epoch=? AND r=?", (epoch,r)))


class SheetWriter(ContentHandler):
    """Copy the worksheet XML while replacing just the translated cells."""
    def __init__(self, stream, db, meta, p):
        super().__init__()
        self.xml = XMLGenerator(stream, encoding="utf-8", short_empty_elements=True)
        self.db, self.meta, self.p = db, meta, p
        self.stack = []
        self.row = self.col = self.skip = 0
        self.edits = {}

    def startDocument(self):
        self.xml.startDocument()

    def string_cell(self, name, attrs, value):
        prefix = name[:-1]
        self.xml.startElement(name, dict(attrs, t="inlineStr"))
        self.xml.startElement(prefix+"is", {})
        self.xml.startElement(prefix+"t", {"xml:space":"preserve"})
        self.xml.characters(value)
        for tag in (prefix+"t", prefix+"is", name):
            self.xml.endElement(tag)

    def startElement(self, name, attrs):
        parent = self.stack[-1] if self.stack else ""
        tag = name.split(":")[-1]
        self.stack.append(tag)
        if self.skip:
            self.skip += 1
            return
        if tag == "dimension" and parent == "worksheet" and not self.p["mirror"]:
            attrs = dict(attrs, ref=f'A1:{get_column_letter(self.meta["width"]+1)}{self.meta["height"]}')
        if (tag,parent) == ("row","sheetData"):
            self.row = int(attrs.get("r", self.row+1))
            self.col = 0
            self.edits = changes(self.db,self.p["epoch"],self.row-1)
        if (tag,parent) == ("c","row"):
            ref = attrs.get("r")
            self.col = column_index_from_string(re.match(r"[A-Za-z]+",ref)[0]) if ref else self.col+1
            if self.p["mirror"] and self.col-1 in self.edits:
                self.string_cell(name, attrs, self.edits[self.col-1])
                self.skip = 1
                return
        self.xml.startElement(name,attrs)

    def endElement(self,name):
        tag = self.stack.pop()
        if self.skip:
            self.skip -= 1
            return
        if tag == "row" and self.stack[-1:] == ["sheetData"] and not self.p["mirror"]:
            value = self.p["header"] if self.row == 1 else self.edits.get(-1,"")
            if value:
                ref = get_column_letter(self.meta["width"]+1)+str(self.row)
                self.string_cell(name[:-3]+"c",{"r":ref},value)
        self.xml.endElement(name)

    def characters(self,text):
        if not self.skip:
            self.xml.characters(text)

    def processingInstruction(self,target,data):
        if not self.skip:
            self.xml.processingInstruction(target,data)


def write_book(path, output, db, meta, p):
    with ZipFile(path) as src, ZipFile(output,"w",allowZip64=True) as dest:
        for member in src.infolist():
            with src.open(member) as entry, dest.open(copy.copy(member),"w",force_zip64=True) as out:
                if member.filename == meta["sheet"]:
                    parser = make_parser()
                    parser.setFeature(feature_external_ges, False)
                    parser.setContentHandler(SheetWriter(out,db,meta,p))
                    parser.parse(entry)
                else:
                    shutil.copyfileobj(entry,out,1024*1024)


def export(path,p):
    output = path.with_name(path.stem+"."+uuid.uuid4().hex+".download"+path.suffix)
    try:
        with closing(connect(path)) as db:
            db.execute("BEGIN")
            meta = json.loads(db.execute("SELECT data FROM info").fetchone()[0])
            if path.suffix == ".csv":
                with path.open(encoding="utf-8-sig",newline="") as src, output.open("x",encoding="utf-8-sig",newline="") as dest:
                    writer = csv.writer(dest, **dict(meta["csv"],doublequote=True))
                    cursor = iter(db.execute("SELECT r,c,text FROM edits WHERE epoch=? ORDER BY r,c",
                                             (p["epoch"],)))
                    change = next(cursor, None)
                    for r,row in enumerate(csv.reader(csv_lines(src),**meta["csv"])):
                        row.extend([""]*(meta["width"]-len(row)))
                        edits = {}
                        while change is not None and change[0] == r:
                            edits[change[1]] = change[2]
                            change = next(cursor, None)
                        if p["mirror"]:
                            for c,value in edits.items():
                                if c >= 0:
                                    row[c] = csv_safe(value)
                        else:
                            row.append(p["header"] if r == 0 else csv_safe(edits.get(-1,"")))
                        writer.writerow(row)
            else:
                write_book(path,output,db,meta,p)
        return {"download":output.name}
    except BaseException:
        output.unlink(missing_ok=True)
        raise


def csv_safe(value):
    return "'"+value if value.lstrip().startswith(("=","+","-","@")) else value
