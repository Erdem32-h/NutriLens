"""Bulk importer for Open Food Facts Turkey products into community_products.

Mirrors lib/features/product/data/mappers/category_mapper.dart rules so every
imported row lands in one of NutriLens's 21 canonical categories with
`source = 'off_bulk'` and `ON CONFLICT (barcode) DO NOTHING` (never overwrites
existing community or user-curated rows).

License: Open Food Facts database is ODbL; images are CC-BY-SA. See
wiki/02-decisions-log.md (2026-12-12) for attribution & share-alike terms.
"""

from __future__ import annotations

import argparse
import json
import re
import sys
import time
import urllib.error
import urllib.parse
import urllib.request
from collections import defaultdict
from pathlib import Path
from typing import Any

USER_AGENT = "NutriLens/1.5 (https://github.com/Erdem32-h/NutriLens)"
OFF_SEARCH_URL = "https://world.openfoodfacts.org/api/v2/search"
OFF_FIELDS = ",".join(
    [
        "code",
        "product_name",
        "product_name_tr",
        "brands",
        "image_front_url",
        "image_url",
        "ingredients_text",
        "ingredients_text_tr",
        "additives_tags",
        "nutriments",
        "nova_group",
        "nutriscore_grade",
        "categories_tags",
    ]
)

# Exact mirror of lib/features/product/data/mappers/category_mapper.dart.
# First match wins; specific rules precede generic ones (e.g. yogurt before milk).
CATEGORY_RULES: tuple[tuple[str, str], ...] = (
    ("yogurt", "yogurt"),
    ("cheese", "peynir"),
    ("butter", "yag"),
    ("margarine", "yag"),
    ("biscuit", "biskuvi"),
    ("cookie", "biskuvi"),
    ("cracker", "biskuvi"),
    ("chocolate", "cikolata"),
    ("candies", "sekerleme"),
    ("candy", "sekerleme"),
    ("chips", "cips"),
    ("crisps", "cips"),
    ("nuts", "kuruyemis"),
    ("soda", "gazli_icecek"),
    ("carbonated", "gazli_icecek"),
    ("fruit-juice", "meyve_suyu"),
    ("juice", "meyve_suyu"),
    ("waters", "su"),
    ("coffee", "kahve_cay"),
    ("teas", "kahve_cay"),
    ("breakfast-cereal", "gevrek"),
    ("bread", "ekmek"),
    ("pasta", "makarna"),
    ("legumes", "makarna"),
    ("cereals", "gevrek"),
    ("canned", "hazir_yemek"),
    ("meals", "hazir_yemek"),
    ("sauce", "sos"),
    ("ketchup", "sos"),
    ("jam", "recel_bal"),
    ("honey", "recel_bal"),
    ("charcuterie", "et_sarkuteri"),
    ("sausage", "et_sarkuteri"),
    ("ice-cream", "dondurma"),
    ("milk", "sut"),
    ("dairies", "sut"),
)

# OFF English category tags queried per canonical NutriLens category.
CATEGORY_SEARCH_TAGS: dict[str, tuple[str, ...]] = {
    "yogurt": ("yogurts",),
    "peynir": ("cheeses",),
    "yag": ("butters", "margarines"),
    "biskuvi": ("biscuits", "crackers", "cookies"),
    "cikolata": ("chocolates",),
    "sekerleme": ("candies",),
    "cips": ("chips-and-fries", "crisps"),
    "kuruyemis": ("nuts",),
    "gazli_icecek": ("sodas", "carbonated-drinks"),
    "meyve_suyu": ("fruit-juices", "juices-and-nectars"),
    "su": ("waters", "mineral-waters"),
    "kahve_cay": ("coffees", "teas"),
    "gevrek": ("breakfast-cereals", "cereals-and-their-products"),
    "ekmek": ("breads",),
    "makarna": ("pastas", "legumes"),
    "hazir_yemek": ("meals", "canned-foods"),
    "sos": ("sauces", "ketchup"),
    "recel_bal": ("jams", "honeys"),
    "et_sarkuteri": ("charcuteries", "sausages"),
    "dondurma": ("ice-creams-and-sorbets",),
    "sut": ("milks",),
}

CORE_NUTRIMENT_KEYS: tuple[str, ...] = (
    "energy_kcal",
    "fat",
    "saturated_fat",
    "carbohydrates",
    "sugars",
    "salt",
    "fiber",
    "proteins",
)

BARCODE_RE = re.compile(r"^\d{8,14}$")


def map_category(tags: list[str] | None) -> str | None:
    """Map OFF categories_tags to canonical NutriLens category id."""
    if not tags:
        return None
    hay = " ".join(str(t) for t in tags).lower()
    for keyword, category_id in CATEGORY_RULES:
        if keyword in hay:
            return category_id
    return None


def _to_float(val: Any) -> float | None:
    if val is None or isinstance(val, bool):
        return None
    try:
        num = float(val)
    except (TypeError, ValueError):
        return None
    if num != num:  # NaN
        return None
    return num


def _bounded(val: float | None, hi: float) -> float | None:
    if val is None or val < 0 or val > hi:
        return None
    return round(val, 2)


def extract_nutriments(raw: dict[str, Any] | None) -> dict[str, float | None]:
    """Normalize OFF 100g nutriments to NutriLens JSONB schema."""
    src = raw if isinstance(raw, dict) else {}

    kcal = _to_float(src.get("energy-kcal_100g"))
    if kcal is None:
        kj = _to_float(src.get("energy_100g"))
        if kj is not None and kj >= 0:
            kcal = kj / 4.184

    salt = _to_float(src.get("salt_100g"))
    if salt is None:
        sodium = _to_float(src.get("sodium_100g"))
        if sodium is not None and sodium >= 0:
            salt = sodium * 2.5

    return {
        "energy_kcal": _bounded(kcal, 1000.0),
        "fat": _bounded(_to_float(src.get("fat_100g")), 100.0),
        "saturated_fat": _bounded(_to_float(src.get("saturated-fat_100g")), 100.0),
        "trans_fat": _bounded(_to_float(src.get("trans-fat_100g")), 100.0),
        "carbohydrates": _bounded(_to_float(src.get("carbohydrates_100g")), 100.0),
        "sugars": _bounded(_to_float(src.get("sugars_100g")), 100.0),
        "salt": _bounded(salt, 100.0),
        "fiber": _bounded(_to_float(src.get("fiber_100g")), 100.0),
        "proteins": _bounded(_to_float(src.get("proteins_100g")), 100.0),
    }


def count_core_nutriments(nutriments: dict[str, float | None]) -> int:
    return sum(1 for k in CORE_NUTRIMENT_KEYS if nutriments.get(k) is not None)


def _clean_text(val: Any, max_len: int = 2000) -> str | None:
    if not isinstance(val, str):
        return None
    text = re.sub(r"\s+", " ", val).strip()
    if not text:
        return None
    return text[:max_len]


def filter_and_normalize(
    raw: dict[str, Any],
    min_core_nutriments: int = 4,
) -> dict[str, Any] | None:
    """Validate quality gates and return a community_products row dict, or None."""
    barcode = str(raw.get("code") or "").strip()
    if not BARCODE_RE.match(barcode):
        return None

    name = _clean_text(raw.get("product_name_tr"), 200) or _clean_text(
        raw.get("product_name"), 200
    )
    if not name or len(name) < 2:
        return None

    categories_tags = raw.get("categories_tags")
    if not isinstance(categories_tags, list):
        return None
    category = map_category(categories_tags)
    if category is None:
        return None

    nutriments = extract_nutriments(raw.get("nutriments"))
    if count_core_nutriments(nutriments) < min_core_nutriments:
        return None

    ingredients = _clean_text(raw.get("ingredients_text_tr"), 3000) or _clean_text(
        raw.get("ingredients_text"), 3000
    )
    brand = _clean_text(raw.get("brands"), 200)

    image_url = _clean_text(raw.get("image_front_url"), 500) or _clean_text(
        raw.get("image_url"), 500
    )
    if image_url and not image_url.startswith("https://"):
        image_url = None

    raw_additives = raw.get("additives_tags")
    additives_tags = (
        [str(t).strip() for t in raw_additives if isinstance(t, str) and t.strip()]
        if isinstance(raw_additives, list)
        else []
    )

    nova_raw = raw.get("nova_group")
    nova_group: int | None = None
    if isinstance(nova_raw, (int, float)) and not isinstance(nova_raw, bool):
        n_int = int(nova_raw)
        if 1 <= n_int <= 4:
            nova_group = n_int
    elif isinstance(nova_raw, str) and nova_raw.strip() in {"1", "2", "3", "4"}:
        nova_group = int(nova_raw.strip())

    nutriscore_raw = raw.get("nutriscore_grade")
    nutriscore_grade: str | None = None
    if isinstance(nutriscore_raw, str):
        g = nutriscore_raw.strip().lower()
        if g in {"a", "b", "c", "d", "e"}:
            nutriscore_grade = g

    return {
        "barcode": barcode,
        "product_name": name,
        "brand": brand,
        "image_url": image_url,
        "ingredients_text": ingredients,
        "additives_tags": additives_tags,
        "nutriments": nutriments,
        "nova_group": nova_group,
        "nutriscore_grade": nutriscore_grade,
        "source": "off_bulk",
        "category": category,
    }


def quality_rank_key(row: dict[str, Any]) -> tuple[int, int, int, int]:
    """Prefer rows with ingredients, more nutriments, nova_group, and image."""
    return (
        1 if row.get("ingredients_text") else 0,
        count_core_nutriments(row["nutriments"]),
        1 if row.get("nova_group") is not None else 0,
        1 if row.get("image_url") else 0,
    )


def fetch_off_page(
    category_tag: str,
    page: int = 1,
    page_size: int = 50,
    country_tag: str = "turkey",
    timeout: int = 30,
    retries: int = 3,
) -> list[dict[str, Any]]:
    params = urllib.parse.urlencode(
        {
            "countries_tags_en": country_tag,
            "categories_tags_en": category_tag,
            "fields": OFF_FIELDS,
            "page": page,
            "page_size": page_size,
            "sort_by": "unique_scans_n",
        }
    )
    url = f"{OFF_SEARCH_URL}?{params}"
    last_err: Exception | None = None
    for attempt in range(retries + 1):
        req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                payload = json.loads(resp.read().decode("utf-8"))
            products = payload.get("products")
            return products if isinstance(products, list) else []
        except urllib.error.HTTPError as exc:
            last_err = exc
            if exc.code in {429, 500, 502, 503, 504} and attempt < retries:
                time.sleep(2.0 * (2**attempt))
                continue
            raise
        except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
            last_err = exc
            if attempt < retries:
                time.sleep(2.0 * (2**attempt))
                continue
            raise
    assert last_err is not None
    raise last_err


def collect_tr_products(
    per_category_target: int = 25,
    pages_per_tag: int = 2,
    delay_seconds: float = 1.2,
    only_categories: set[str] | None = None,
    existing_rows: list[dict[str, Any]] | None = None,
    verbose: bool = True,
) -> list[dict[str, Any]]:
    """Fetch, filter, deduplicate, and rank OFF TR products across all categories."""
    by_barcode: dict[str, dict[str, Any]] = {}
    by_category: dict[str, list[dict[str, Any]]] = defaultdict(list)

    for row in existing_rows or []:
        bc = row.get("barcode")
        cat = row.get("category")
        if bc and cat and bc not in by_barcode:
            by_barcode[bc] = row
            by_category[cat].append(row)

    for category_id, off_tags in CATEGORY_SEARCH_TAGS.items():
        if only_categories and category_id not in only_categories:
            continue
        for tag in off_tags:
            if len(by_category[category_id]) >= per_category_target * 2:
                break
            for page in range(1, pages_per_tag + 1):
                try:
                    raw_items = fetch_off_page(tag, page=page, page_size=50)
                except (urllib.error.URLError, TimeoutError, json.JSONDecodeError) as exc:
                    if verbose:
                        print(
                            f"[warn] {category_id}/{tag} p{page} failed: {exc}",
                            file=sys.stderr,
                        )
                    break

                if not raw_items:
                    break

                for raw in raw_items:
                    normalized = filter_and_normalize(raw)
                    if normalized is None:
                        continue
                    bc = normalized["barcode"]
                    if bc in by_barcode:
                        continue
                    by_barcode[bc] = normalized
                    by_category[normalized["category"]].append(normalized)

                time.sleep(delay_seconds)
                if len(raw_items) < 50:
                    break

        if verbose:
            print(
                f"  {category_id:15s}: {len(by_category[category_id])} candidates",
                file=sys.stderr,
            )

    selected: list[dict[str, Any]] = []
    for category_id in sorted(by_category.keys()):
        ranked = sorted(by_category[category_id], key=quality_rank_key, reverse=True)
        selected.extend(ranked[:per_category_target])

    return selected


def _sql_literal(val: Any) -> str:
    if val is None:
        return "NULL"
    if isinstance(val, int):
        return str(val)
    text = str(val).replace("'", "''")
    return f"'{text}'"


def _sql_jsonb(val: Any) -> str:
    encoded = json.dumps(val, ensure_ascii=False).replace("'", "''")
    return f"'{encoded}'::jsonb"


def render_insert_sql(rows: list[dict[str, Any]], batch_size: int = 50) -> list[str]:
    """Render idempotent INSERT statements (ON CONFLICT DO NOTHING)."""
    columns = (
        "barcode, product_name, brand, image_url, ingredients_text, "
        "additives_tags, nutriments, nova_group, nutriscore_grade, source, category"
    )
    batches: list[str] = []
    for i in range(0, len(rows), batch_size):
        chunk = rows[i : i + batch_size]
        values_sql = []
        for r in chunk:
            values_sql.append(
                "("
                + ", ".join(
                    [
                        _sql_literal(r["barcode"]),
                        _sql_literal(r["product_name"]),
                        _sql_literal(r["brand"]),
                        _sql_literal(r["image_url"]),
                        _sql_literal(r["ingredients_text"]),
                        _sql_jsonb(r["additives_tags"]),
                        _sql_jsonb(r["nutriments"]),
                        _sql_literal(r["nova_group"]),
                        _sql_literal(r["nutriscore_grade"]),
                        _sql_literal(r["source"]),
                        _sql_literal(r["category"]),
                    ]
                )
                + ")"
            )
        stmt = (
            f"INSERT INTO public.community_products ({columns})\nVALUES\n  "
            + ",\n  ".join(values_sql)
            + "\nON CONFLICT (barcode) DO NOTHING;"
        )
        batches.append(stmt)
    return batches


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(
        description="Fetch and filter Open Food Facts TR products for community_products."
    )
    parser.add_argument("--per-category", type=int, default=25)
    parser.add_argument("--pages-per-tag", type=int, default=2)
    parser.add_argument("--delay", type=float, default=1.2)
    parser.add_argument("--only-categories", type=str, default=None)
    parser.add_argument("--merge-json", type=Path, default=None)
    parser.add_argument("--output-json", type=Path, default=None)
    parser.add_argument("--output-sql-dir", type=Path, default=None)
    parser.add_argument("--batch-size", type=int, default=50)
    args = parser.parse_args(argv)

    only_cats = (
        {c.strip() for c in args.only_categories.split(",") if c.strip()}
        if args.only_categories
        else None
    )
    existing = (
        json.loads(args.merge_json.read_text(encoding="utf-8"))
        if args.merge_json and args.merge_json.exists()
        else None
    )

    rows = collect_tr_products(
        per_category_target=args.per_category,
        pages_per_tag=args.pages_per_tag,
        delay_seconds=args.delay,
        only_categories=only_cats,
        existing_rows=existing,
    )

    counts: dict[str, int] = defaultdict(int)
    for r in rows:
        counts[r["category"]] += 1

    print(f"\nTotal selected: {len(rows)} products across {len(counts)} categories")
    ge15 = sum(1 for c in counts.values() if c >= 15)
    print(f"Categories with >=15 products: {ge15}/{len(CATEGORY_SEARCH_TAGS)}")
    for cat in sorted(CATEGORY_SEARCH_TAGS.keys()):
        print(f"  {cat:15s}: {counts.get(cat, 0)}")

    if args.output_json:
        args.output_json.parent.mkdir(parents=True, exist_ok=True)
        args.output_json.write_text(
            json.dumps(rows, ensure_ascii=False, indent=2), encoding="utf-8"
        )
        print(f"Wrote JSON: {args.output_json}")

    if args.output_sql_dir:
        args.output_sql_dir.mkdir(parents=True, exist_ok=True)
        batches = render_insert_sql(rows, batch_size=args.batch_size)
        for idx, sql in enumerate(batches, start=1):
            p = args.output_sql_dir / f"batch_{idx:02d}.sql"
            p.write_text(sql, encoding="utf-8")
        print(f"Wrote {len(batches)} SQL batch files to {args.output_sql_dir}")

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
