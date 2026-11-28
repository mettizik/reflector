import unittest

from sync_emotions import parse_rows, render


class SyncEmotionsTest(unittest.TestCase):
    def test_parses_rows_and_skips_other_lines(self):
        text = 'const x = 1;\n  (7, "гнів", -0.78, 0.65, "Гаряча хвиля."),\n  (8, "сум", -0.5, -0.4, "Тиша."),\n'
        self.assertEqual(
            parse_rows(text),
            [[7, "гнів", -0.78, 0.65, "Гаряча хвиля."], [8, "сум", -0.5, -0.4, "Тиша."]],
        )

    def test_render_is_valid_js_array(self):
        out = render([[1, "а", 0.1, 0.2, "б"]])
        self.assertIn('[1, "а", 0.1, 0.2, "б"]', out)


if __name__ == "__main__":
    unittest.main()
