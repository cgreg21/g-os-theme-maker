import json
import tempfile
import unittest
from pathlib import Path

from scripts.gi_docgen_inventory import build_manifests, load_index, output_name


class GiDocGenInventoryTests(unittest.TestCase):
    def write_index(self, directory, filename="index.json"):
        path = directory / filename
        path.write_text(
            json.dumps(
                {
                    "meta": {
                        "ns": "GLib",
                        "version": "2.91",
                        "generator": "gi-docgen",
                        "generator-version": "2026.1",
                    },
                    "symbols": [
                        {"type": "function", "name": "g_file_get_contents", "ident": "g_file_get_contents"},
                        {"type": "class", "name": "GApplication", "ctype": "GApplication"},
                        {"type": "method", "name": "run", "type_name": "Application", "ident": "g_application_run"},
                    ],
                    "terms": {},
                }
            ),
            encoding="utf-8",
        )
        return path

    def test_load_index_keeps_symbol_metadata_and_marks_urls_unresolved(self):
        with tempfile.TemporaryDirectory() as temporary:
            path = self.write_index(Path(temporary))
            manifest = load_index(path)

        self.assertEqual(manifest["meta"]["namespace"], "GLib")
        self.assertEqual(manifest["symbol_count"], 3)
        self.assertEqual(manifest["counts_by_type"], {"class": 1, "function": 1, "method": 1})
        self.assertIsNone(manifest["symbols"][0]["source_page_url"])
        self.assertEqual(manifest["symbols"][0]["translation_status"], "à traduire")

    def test_build_manifests_writes_one_file_per_namespace_and_version(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            index = self.write_index(root)
            output = root / "out"

            written = build_manifests([index], output)

            self.assertEqual([path.name for path in written], ["glib-2-91.json"])
            saved = json.loads(written[0].read_text(encoding="utf-8"))
            self.assertEqual(saved["symbol_count"], 3)

    def test_rejects_duplicate_namespace_and_version(self):
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            first = self.write_index(root, "first.json")
            second = self.write_index(root, "second.json")

            with self.assertRaisesRegex(ValueError, "fourni plusieurs fois"):
                build_manifests([first, second], root / "out")

    def test_rejects_invalid_index(self):
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "invalid.json"
            path.write_text('{"meta": {}, "symbols": []}', encoding="utf-8")

            with self.assertRaisesRegex(ValueError, "meta.ns"):
                load_index(path)

    def test_output_name_is_safe(self):
        self.assertEqual(output_name("GioUnix", "2.0"), "giounix-2-0.json")


if __name__ == "__main__":
    unittest.main()
