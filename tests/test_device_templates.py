"""Invalid templates must be rejected before either generated script is written."""
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"tools"))
from device_templates import compile_devices, sync


class DeviceTemplates(unittest.TestCase):
    def test_current_catalog(self):
        self.assertEqual(len(sync()), 33)

    def test_invalid_templates(self):
        piece = {"kind":"pad", "flags":["inlays"]}
        for rows in ([], [piece,piece], [{**piece,"role":"grey"}],
                     [{**piece,"flags":["thin"]}], [{**piece,"flags":["ghost"]}],
                     [{**piece,"flags":["solid","solid"]}], [{**piece,"background":1}],
                     [{**piece,"kind":"not a kind"}], [{**piece,"unknown":True}]):
            with self.subTest(rows=rows), self.assertRaises(ValueError):
                compile_devices(rows)


if __name__=="__main__":
    unittest.main()
