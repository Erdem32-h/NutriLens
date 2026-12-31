"""Turn the Ministry of Agriculture's counterfeit list (CSV) into reviewable SQL.

The site's robots.txt closes it to bots, so a person copies the tables from
https://guvenilirgida.tarimorman.gov.tr/gkd into a CSV (UTF-8, header row).

    python tools/counterfeit_import/import_list.py list.csv out.sql

The SQL replaces the whole table, so the CSV must hold the complete current
list. Nothing is sent anywhere: read out.sql, then run it by hand.
"""

from __future__ import annotations

import csv
import io
import re
import sys
import uuid
from datetime import datetime
from pathlib import Path

SOURCE_URL = "https://guvenilirgida.tarimorman.gov.tr/gkd"
# Fixed, so an unchanged record keeps its id and a dismissed alert stays dismissed.
_NAMESPACE = uuid.uuid5(uuid.NAMESPACE_URL, SOURCE_URL)

# column -> accepted headers, normalized
HEADERS = {
    "company": ("firma adi", "firma"),
    "brand": ("marka",),
    "product": ("urun adi", "urun"),
    "violation": ("uygunsuzluk", "uygunsuzluk nedeni"),
    "batch": ("parti no", "parti seri no", "parti numarasi"),
    "date": ("duyuru tarihi", "tarih"),
    "province": ("il",),
    "category": ("urun grubu", "grup"),
    "barcode": ("barkod",),
}
REQUIRED = ("brand", "product", "violation")
_TR = str.maketrans("ıİşŞğĞüÜöÖçÇ", "iisSgGuUoOcC")


def _header_key(text: str) -> str:
    return re.sub(r"[^a-z0-9]+", " ", text.translate(_TR).lower()).strip()


def _clean(text: str | None) -> str | None:
    text = re.sub(r"\s+", " ", text or "").strip()
    return None if text in ("", "-") else text


def _date(text: str | None, line: int) -> str | None:
    if text is None:
        return None
    for fmt in ("%d.%m.%Y", "%d/%m/%Y", "%Y-%m-%d"):
        try:
            return datetime.strptime(text, fmt).date().isoformat()
        except ValueError:
            continue
    raise ValueError(f"satir {line}: tarih okunamadi: {text}")


def parse(text: str) -> tuple[list[dict[str, str | None]], int]:
    """Returns the records and how many rows were skipped for lack of a brand."""
    first_line = text.lstrip("\ufeff").split("\n", 1)[0]
    delimiter = max(";,\t", key=first_line.count)
    reader = csv.reader(io.StringIO(text.lstrip("\ufeff")), delimiter=delimiter)
    keys = [_header_key(h) for h in next(reader, [])]
    index = {
        column: next((keys.index(n) for n in names if n in keys), None)
        for column, names in HEADERS.items()
    }
    missing = [HEADERS[c][0] for c in REQUIRED if index[c] is None]
    if missing:
        raise ValueError(f"eksik sutun: {', '.join(missing)}")

    records: dict[str, dict[str, str | None]] = {}
    skipped = 0
    for cells in reader:
        if not any(c.strip() for c in cells):
            continue
        line = reader.line_num
        row = {
            c: _clean(cells[i]) if i is not None and i < len(cells) else None
            for c, i in index.items()
        }
        if row["product"] is None or row["violation"] is None:
            raise ValueError(f"satir {line}: urun adi veya uygunsuzluk bos")
        if row["brand"] is None:
            # Unbranded goods cannot be told apart by a scan.
            skipped += 1
            continue
        if row["barcode"] and not re.fullmatch(r"\d{8,14}", row["barcode"]):
            raise ValueError(f"satir {line}: gecersiz barkod: {row['barcode']}")
        detail = [
            f"{label}: {row[c]}"
            for c, label in (("batch", "Parti no"), ("company", "Firma"))
            if row[c]
        ]
        record = {
            "brand_name": row["brand"],
            "product_name": row["product"],
            "category": row["category"],
            "violation_type": row["violation"],
            "violation_detail": " · ".join(detail) or None,
            "province": row["province"],
            "detection_date": _date(row["date"], line),
            "barcode": row["barcode"],
            "source_url": SOURCE_URL,
        }
        identity = "\x1f".join(v or "" for v in record.values())
        record_id = str(uuid.uuid5(_NAMESPACE, identity))
        records[record_id] = {"id": record_id, **record}
    return list(records.values()), skipped


def _literal(value: str | None) -> str:
    return "null" if value is None else "'" + value.replace("'", "''") + "'"


def render_sql(records: list[dict[str, str | None]]) -> str:
    if not records:
        raise ValueError("liste bos; tablo bosaltilmadi")
    columns = list(records[0])
    values = ",\n".join(
        "  (" + ", ".join(_literal(r[c]) for c in columns) + ")" for r in records
    )
    return (
        "begin;\n"
        "delete from public.counterfeit_products;\n"
        f"insert into public.counterfeit_products ({', '.join(columns)}) values\n"
        f"{values};\n"
        "commit;\n"
    )


def main(argv: list[str]) -> int:
    if len(argv) != 3:
        print(__doc__)
        return 2
    try:
        records, skipped = parse(Path(argv[1]).read_text(encoding="utf-8"))
        sql = render_sql(records)
    except ValueError as error:
        print(f"Hata: {error}", file=sys.stderr)
        return 1
    Path(argv[2]).write_text(sql, encoding="utf-8", newline="\n")
    print(f"{len(records)} kayit yazildi, markasiz {skipped} satir atlandi.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
