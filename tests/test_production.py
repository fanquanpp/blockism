"""Negative cases and isolated CLI write/read round trips."""
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0,str(Path(__file__).resolve().parents[1]/"tools"))
import production as prod


class Production(unittest.TestCase):
    def setUp(self):
        directory = tempfile.TemporaryDirectory()
        self.addCleanup(directory.cleanup)
        for key in ("EVENTS","ENV","SIDE"):
            original = getattr(prod,key)
            path = Path(directory.name)/original.name
            path.write_bytes(original.read_bytes())
            scope = patch.object(prod,key,path)
            scope.start()
            self.addCleanup(scope.stop)

    def test_edit(self):
        prod.edit("ch01.page.intro/enter",{"pace":1.25,"motion":"unfold"})
        prod.edit("env/eye",{"decay":3.5})
        cues,env = prod.load()
        self.assertEqual(cues[0]["pace"],1.25)
        self.assertEqual(env["eye"]["decay"],3.5)

    def test_rejected(self):
        before = [p.read_bytes() for p in (prod.EVENTS,prod.ENV,prod.SIDE)]
        for target,patch_data in [
            ("ch01.page.intro/enter",{"plate":"unknown"}),
            ("ch01.page.connection/step2",{"end":-1}),
            ("ch01.page.intro/clear",{"end":1}),
            ("ch01.page.layers/quest",{"title":["missing"]}),
            ("ch01.page.intro/quest",{"steps":["clear"]}),
            ("ch01.page.intro/enter",{"pace":float("nan")}),
            ("env/eye",{"lock":True}),("env/veil",{"exit_margin":-1}),
            ("env/timed",{"on":.95,"slow_on":.8}),("env/catch",{"fall":0}),
            ("goal/ch01.folds",{"goal":7}),("env/unknown",{"phase":1})]:
            with self.subTest(target=target), self.assertRaises(ValueError):
                prod.edit(target,patch_data)
        self.assertEqual(before,[p.read_bytes() for p in (prod.EVENTS,prod.ENV,prod.SIDE)])

    def test_malformed(self):
        for name,field,value in (("connection","seat",[9,8,1]), ("intro","cues",None),
                                 ("fold","fold_x",float("inf")), ("echo","quest",{})):
            events = prod.read(prod.EVENTS)
            events["ch01.page."+name][field] = value
            with self.subTest(name=name), self.assertRaises(ValueError):
                prod.validate(events,prod.read(prod.ENV))

    def test_shared_hints(self):
        for room in prod.read(prod.ROOT/"data/story_rooms.json"):
            self.assertNotIn("空格",room["hint"],room["id"])

    def test_duplicate(self):
        prod.ENV.write_text('{"eye":1,"eye":2}',"utf8")
        with self.assertRaisesRegex(ValueError,"duplicate"):
            prod.load()


if __name__=="__main__":
    unittest.main()
