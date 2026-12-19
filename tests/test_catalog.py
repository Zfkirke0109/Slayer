"""Rebuild the catalog in isolation and compare every row with the release."""
import json
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tools/havoc"
CATALOG = Path("game/scripts/havoc_data.gd")


class CatalogTest(unittest.TestCase):
    def setUp(self):
        temp = tempfile.TemporaryDirectory()
        self.addCleanup(temp.cleanup)
        project = Path(temp.name)
        self.tools = project / "tools/havoc"
        self.tools.mkdir(parents=True)
        self.output = project / CATALOG
        self.output.parent.mkdir(parents=True)
        self.release = (ROOT / CATALOG).read_bytes()
        shutil.copy(SOURCE / "catalog.py", self.tools)
        for path in SOURCE.glob("*.json"):
            shutil.copy(path, self.tools)

    def compile(self, valid=True):
        self.output.write_bytes(b"previous catalog")
        result = subprocess.run([sys.executable, str(self.tools / "catalog.py")],
                                capture_output=True, text=True)
        if valid:
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertTrue(self.output.read_bytes() == self.release,
                            "generated rows differ from the shipped catalog")
        else:
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("ValueError", result.stderr)
            self.assertEqual(self.output.read_bytes(), b"previous catalog")

    def test_release(self):
        self.compile()

    def test_swapping_river_profiles(self):
        path = self.tools / "forest.json"
        data = json.loads(path.read_bytes())
        rows = data["ACTORS"]
        ids = [row["id"] for row in rows]
        i, j = ids.index("river_1_1"), ids.index("river_1_2")
        rows[i], rows[j] = rows[j], rows[i]
        path.write_text(json.dumps(data))
        self.compile()

    def test_reversed_sources(self):
        for path in self.tools.glob("*.json"):
            data = json.loads(path.read_bytes())
            for rows in (data.values() if isinstance(data, dict) else [data]):
                if isinstance(rows, list):
                    rows.reverse()
            path.write_text(json.dumps(data))
        self.compile()

    def test_invalid_ids_do_not_replace_catalog(self):
        source = (SOURCE / "forest.json").read_bytes()
        for group, key in [("ACTORS", "id"), ("ITEMS", "key"), ("LEVELS", "id")]:
            for replacement in ("unknown", json.loads(source)[group][0][key], None):
                with self.subTest(group=group, replacement=replacement):
                    data = json.loads(source)
                    data[group][-1][key] = replacement
                    (self.tools / "forest.json").write_text(json.dumps(data))
                    self.compile(valid=False)

    def test_missing_override(self):
        path = self.tools / "forest.json"
        data = json.loads(path.read_bytes())
        data["ACTORS"] = [row for row in data["ACTORS"] if row["id"] != "vesper"]
        path.write_text(json.dumps(data))
        self.compile(valid=False)


if __name__ == "__main__":
    unittest.main()
