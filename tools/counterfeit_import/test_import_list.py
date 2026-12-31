"""Run: python -m unittest discover -s tools/counterfeit_import"""

import unittest

from import_list import parse, render_sql

HEADER = "Duyuru Tarihi;Firma Adı;Marka;Ürün Adı;Uygunsuzluk;Parti No;İl\n"
ROW = "05.12.2026;Örnek Gıda A.Ş.;Örnek'in;TEREYAĞI;Bitkisel yağ tespiti;P-1;Ankara\n"


class ImportListTests(unittest.TestCase):
    def test_reads_a_row(self):
        records, skipped = parse("\ufeff" + HEADER + ROW)
        self.assertEqual(skipped, 0)
        record = records[0]
        self.assertEqual(record["brand_name"], "Örnek'in")
        self.assertEqual(record["detection_date"], "2026-12-05")
        self.assertEqual(record["province"], "Ankara")
        self.assertEqual(
            record["violation_detail"], "Parti no: P-1 · Firma: Örnek Gıda A.Ş."
        )

    def test_same_record_keeps_its_id_and_is_not_doubled(self):
        once, _ = parse(HEADER + ROW)
        twice, _ = parse(HEADER + ROW + ROW)
        self.assertEqual([r["id"] for r in once], [r["id"] for r in twice])

    def test_skips_unbranded_rows(self):
        records, skipped = parse(HEADER + ROW.replace("Örnek'in", "-"))
        self.assertEqual((records, skipped), ([], 1))

    def test_rejects_bad_input(self):
        for text in (
            "Firma;Ürün Adı\nA;B\n",
            HEADER + ROW.replace("05.12.2026", "dün"),
            HEADER + ROW.replace("TEREYAĞI", ""),
        ):
            with self.assertRaises(ValueError):
                parse(text)

    def test_sql_escapes_quotes_and_refuses_to_empty_the_table(self):
        records, _ = parse(HEADER + ROW)
        self.assertIn("'Örnek''in'", render_sql(records))
        with self.assertRaises(ValueError):
            render_sql([])


if __name__ == "__main__":
    unittest.main()
