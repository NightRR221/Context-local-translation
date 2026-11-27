"""Preview raster pictures anchored to the active worksheet in local XLSX files."""
import posixpath
from urllib.parse import quote
from xml.etree import ElementTree as ET
from zipfile import ZipFile

from bulk_table import sheet_paths
from openpyxl.utils.cell import coordinate_to_tuple, get_column_letter

MIMES = {"png": "image/png", "jpg": "image/jpeg", "jpeg": "image/jpeg",
         "gif": "image/gif", "webp": "image/webp", "bmp": "image/bmp"}


def media_type(name):
    if posixpath.dirname(name) != "xl/media":
        return None
    return MIMES.get(name.rsplit(".", 1)[-1].lower())


def xml(book, name):
    if book.getinfo(name).file_size > 16_000_000:
        raise ValueError("Слишком большой XML рисунков.")
    return ET.fromstring(book.read(name))


def links(book, source):
    folder, name = posixpath.split(source)
    path = posixpath.join(folder, "_rels", name + ".rels")
    if path not in book.NameToInfo:
        return {}
    return {rel.get("Id"): (rel.get("Type", "").rsplit("/", 1)[-1],
                            posixpath.normpath(posixpath.join(folder, rel.get("Target", ""))).lstrip("/"))
            for rel in xml(book, path) if rel.get("TargetMode", "Internal") == "Internal"}


def cell_images(book, sheet, path):
    # Excel's "Place in Cell" connects the cell's vm index to a rich-value
    # record, then to an embedded media relationship.
    names = {n.lower(): n for n in book.namelist()}
    parts = ["xl/metadata.xml", "xl/richdata/rdrichvalue.xml",
             "xl/richdata/rdrichvaluestructure.xml", "xl/richdata/richvaluerel.xml"]
    if not all(n in names for n in parts):
        return []
    metadata, values, structures, relation_part = [names[n] for n in parts]
    rels = links(book, relation_part)
    media = []
    for rel in xml(book, relation_part):
        rid = next((v for k, v in rel.attrib.items() if k.endswith("}id")), "")
        kind, name = rels.get(rid, ("", ""))
        media.append(name if kind == "image" and media_type(name) and name in book.NameToInfo else None)
    fields = {}
    for i, shape in enumerate(xml(book, structures)):
        if shape.get("t") == "_localImage":
            for j, key in enumerate(shape.findall("{*}k")):
                if key.get("n") == "_rvRel:LocalImageIdentifier":
                    fields[i] = j
    images = {}
    for i, record in enumerate(xml(book, values)):
        field = fields.get(int(record.get("s", -1)))
        vals = record.findall("{*}v")
        if field is not None and field < len(vals):
            idx = int(vals[field].text)
            if 0 <= idx < len(media) and media[idx]:
                images[i] = media[idx]
    meta = xml(book, metadata)
    future = meta.find("{*}futureMetadata[@name='XLRICHVALUE']")
    if future is None:
        return []
    types = [t.get("name") for t in meta.findall("{*}metadataTypes/{*}metadataType")]
    blocks = [b.find(".//{*}rvb") for b in future.findall("{*}bk")]
    by_vm = {}
    for vm, group in enumerate(meta.findall("{*}valueMetadata/{*}bk"), 1):
        for rc in group.findall("{*}rc"):
            t, idx = int(rc.get("t", 0)), int(rc.get("v", -1))
            if 0 < t <= len(types) and types[t-1] == "XLRICHVALUE" and 0 <= idx < len(blocks) and blocks[idx] is not None:
                image = images.get(int(blocks[idx].get("i", -1)))
                if image:
                    by_vm[str(vm)] = image
    items = []
    if by_vm:
        with book.open(sheet) as stream:
            for _, cell in ET.iterparse(stream):
                media_name = by_vm.get(cell.get("vm"))
                if media_name and cell.tag.endswith("}c") and cell.get("r"):
                    address = cell.get("r")
                    row, _ = coordinate_to_tuple(address)
                    items.append({"row":row-1, "cell":address,
                                  "url":"/api/picture/"+path.name+"/"+quote(media_name, safe="/")})
                cell.clear()
    return items


def pictures(path):
    items = []
    with ZipFile(path) as book:
        if not any(media_type(n) for n in book.namelist()):
            return []
        sheet, _ = sheet_paths(book)
        for kind, drawing in links(book, sheet).values():
            if kind != "drawing":
                continue
            targets = links(book, drawing)
            for anchor in xml(book, drawing):
                origin = anchor.find("{*}from")
                row = int(origin.findtext("{*}row")) if origin is not None else None
                col = int(origin.findtext("{*}col")) if origin is not None else None
                address = get_column_letter(col + 1) + str(row + 1) if col is not None else ""
                for picture in anchor.findall(".//{*}pic"):
                    blip = picture.find(".//{*}blip")
                    if blip is None:
                        continue
                    embed = next((v for k, v in blip.attrib.items() if k.endswith("}embed")), "")
                    kind, media = targets.get(embed, ("", ""))
                    if kind != "image" or not media_type(media) or media not in book.NameToInfo:
                        continue
                    items.append({"row":row, "cell":address,
                                  "url":"/api/picture/"+path.name+"/"+quote(media, safe="/")})
        try:
            items.extend(cell_images(book, sheet, path))
        except (ValueError, KeyError, TypeError, ET.ParseError):
            pass  # Drawing-layer images remain available if optional rich data is invalid.
    return items
