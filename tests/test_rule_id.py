"""The same registry as the build, with mutations kept in memory."""
import sys
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import rule_id


class RuleID(unittest.TestCase):
    def test_workshop_rules(self):
        domains = (rule_id.SKILL, rule_id.BOARD, rule_id.DUET)
        original = [rule_id.fingerprint(x) for x in domains]
        read = Path.read_text
        for name, token, replacement, expected in [
            ("dash.tres", "sprint_speed = 1.5", "sprint_speed = 2.0", [True, False, True]),
            ("dash.tres", "速度型", "前锋", [False]*3),
            ("puzzle_board.gd", "func move(", "func advance(", [False, True, False]),
            ("puzzle_board.gd", "Red jumps", "Red leaps", [False]*3),
            ("duet.gd", "func ready_pair(", "func ready_test(", [False, False, True]),
            ("duet.gd", "双印", "双人", [False]*3),
        ]:
            def changed(path, *args):
                src = read(path, *args)
                if path.name == name:
                    self.assertIn(token, src)
                    return src.replace(token, replacement)
                return src
            with self.subTest(name=name, token=token), patch.object(Path, "read_text", changed):
                self.assertEqual([rule_id.fingerprint(d) != v for d, v in zip(domains, original)], expected)

    def test_dependencies(self):
        read = Path.read_text
        original = tuple(map(rule_id.fingerprint, (rule_id.LAN, rule_id.RELAY)))
        for name, affected in [
            ("scripts/journey/chapters.json", (True, True)),
            ("data/streets.json", (True, True)),
            ("scripts/core/session_controller.gd", (True, True)),
            ("scripts/core/roster_controller.gd", (True, True)),
            ("data/characters/spring.tres", (True, True)),
            ("scripts/journey/team_link.gd", (True, False)),
            ("scripts/world/city_ink.gd", (False, False)),
            ("data/ui/locales.json", (False, False)),
        ]:
            def changed(path, *args):
                source = read(path, *args)
                if path != rule_id.ROOT / name:
                    return source
                return source + ("\njump_units = 123\n" if path.suffix == ".tres" else " ")

            with self.subTest(name=name), patch.object(Path, "read_text", changed):
                updated = tuple(map(rule_id.fingerprint, (rule_id.LAN, rule_id.RELAY)))
                self.assertEqual(tuple(a != b for a, b in zip(original, updated)), affected)


if __name__ == "__main__":
    unittest.main()
