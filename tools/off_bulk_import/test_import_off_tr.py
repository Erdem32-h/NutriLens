"""Unit tests for OFF TR bulk importer."""

from __future__ import annotations

import unittest

from import_off_tr import (
    CATEGORY_SEARCH_TAGS,
    extract_nutriments,
    filter_and_normalize,
    map_category,
    quality_rank_key,
    render_insert_sql,
)


class MapCategoryTests(unittest.TestCase):
    def test_empty_or_unknown_returns_none(self) -> None:
        self.assertIsNone(map_category([]))
        self.assertIsNone(map_category(None))
        self.assertIsNone(map_category(["en:plant-based-foods", "en:spices"]))

    def test_specific_beats_generic_dairy(self) -> None:
        self.assertEqual(
            map_category(["en:dairies", "en:fermented-foods", "en:yogurts"]),
            "yogurt",
        )
        self.assertEqual(
            map_category(["en:dairies", "en:cheeses", "en:white-cheeses"]),
            "peynir",
        )
        self.assertEqual(
            map_category(["en:dairies", "en:butters"]),
            "yag",
        )
        self.assertEqual(map_category(["en:dairies", "en:milks"]), "sut")
        self.assertEqual(
            map_category(["en:cereals-and-potatoes", "en:breads"]),
            "ekmek",
        )
        self.assertEqual(
            map_category(["en:cereals-and-potatoes", "en:pastas"]),
            "makarna",
        )

    def test_all_21_canonical_categories_reachable(self) -> None:
        samples = {
            "yogurt": ["en:yogurts"],
            "peynir": ["en:cheeses"],
            "yag": ["en:butters"],
            "biskuvi": ["en:biscuits"],
            "cikolata": ["en:chocolates"],
            "sekerleme": ["en:candies"],
            "cips": ["en:chips"],
            "kuruyemis": ["en:nuts"],
            "gazli_icecek": ["en:sodas"],
            "meyve_suyu": ["en:fruit-juices"],
            "su": ["en:waters"],
            "kahve_cay": ["en:coffees"],
            "gevrek": ["en:breakfast-cereals"],
            "ekmek": ["en:breads"],
            "makarna": ["en:pastas"],
            "hazir_yemek": ["en:meals"],
            "sos": ["en:sauces"],
            "recel_bal": ["en:honeys"],
            "et_sarkuteri": ["en:sausages"],
            "dondurma": ["en:ice-creams"],
            "sut": ["en:milks"],
        }
        self.assertEqual(set(samples.keys()), set(CATEGORY_SEARCH_TAGS.keys()))
        for expected, tags in samples.items():
            self.assertEqual(map_category(tags), expected)


class ExtractNutrimentsTests(unittest.TestCase):
    def test_converts_kj_to_kcal_and_sodium_to_salt(self) -> None:
        n = extract_nutriments({"energy_100g": 418.4, "sodium_100g": 0.4})
        self.assertEqual(n["energy_kcal"], 100.0)
        self.assertEqual(n["salt"], 1.0)

    def test_drops_negative_and_out_of_range(self) -> None:
        n = extract_nutriments(
            {
                "energy-kcal_100g": 2500,
                "fat_100g": -1,
                "sugars_100g": 120,
                "proteins_100g": 8.5,
            }
        )
        self.assertIsNone(n["energy_kcal"])
        self.assertIsNone(n["fat"])
        self.assertIsNone(n["sugars"])
        self.assertEqual(n["proteins"], 8.5)


class FilterAndNormalizeTests(unittest.TestCase):
    def _valid_raw(self) -> dict:
        return {
            "code": "8690504012345",
            "product_name_tr": "Sütlü Bisküvi",
            "brands": "Ülker",
            "image_front_url": "https://images.openfoodfacts.org/x.jpg",
            "ingredients_text_tr": "Buğday unu, şeker, süt",
            "additives_tags": ["en:e322"],
            "categories_tags": ["en:snacks", "en:biscuits"],
            "nova_group": 4,
            "nutriscore_grade": "D",
            "nutriments": {
                "energy-kcal_100g": 450,
                "fat_100g": 15,
                "carbohydrates_100g": 70,
                "proteins_100g": 7,
            },
        }

    def test_accepts_valid_product(self) -> None:
        row = filter_and_normalize(self._valid_raw())
        self.assertIsNotNone(row)
        assert row is not None
        self.assertEqual(row["barcode"], "8690504012345")
        self.assertEqual(row["category"], "biskuvi")
        self.assertEqual(row["source"], "off_bulk")
        self.assertEqual(row["nova_group"], 4)
        self.assertEqual(row["nutriscore_grade"], "d")

    def test_rejects_fewer_than_four_nutriments(self) -> None:
        raw = self._valid_raw()
        raw["nutriments"] = {"energy-kcal_100g": 450, "fat_100g": 15, "proteins_100g": 7}
        self.assertIsNone(filter_and_normalize(raw))

    def test_rejects_bad_barcode_or_missing_name_or_category(self) -> None:
        for mut in (
            lambda r: r.update(code="abc123"),
            lambda r: r.update(product_name_tr="", product_name=""),
            lambda r: r.update(categories_tags=["en:unknown-thing"]),
        ):
            raw = self._valid_raw()
            mut(raw)
            self.assertIsNone(filter_and_normalize(raw))

    def test_prefers_ingredients_in_ranking(self) -> None:
        with_ing = filter_and_normalize(self._valid_raw())
        raw_no_ing = self._valid_raw()
        raw_no_ing["ingredients_text_tr"] = ""
        without_ing = filter_and_normalize(raw_no_ing)
        assert with_ing and without_ing
        self.assertGreater(quality_rank_key(with_ing), quality_rank_key(without_ing))


class RenderSqlTests(unittest.TestCase):
    def test_escapes_quotes_and_preserves_existing_rows(self) -> None:
        row = {
            "barcode": "8690000000001",
            "product_name": "Chef's Yogurt",
            "brand": "A's Dairy",
            "image_url": None,
            "ingredients_text": "Milk, culture",
            "additives_tags": [],
            "nutriments": {"energy_kcal": 60.0, "proteins": 4.0},
            "nova_group": 1,
            "nutriscore_grade": "a",
            "source": "off_bulk",
            "category": "yogurt",
        }
        stmts = render_insert_sql([row], batch_size=10)
        self.assertEqual(len(stmts), 1)
        self.assertIn("Chef''s Yogurt", stmts[0])
        self.assertIn("'off_bulk'", stmts[0])
        self.assertIn("ON CONFLICT (barcode) DO NOTHING;", stmts[0])


if __name__ == "__main__":
    unittest.main()
