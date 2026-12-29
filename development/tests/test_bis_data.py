"""The generated rankings match the guide lists and the checked item facts."""
import pathlib
import subprocess
import sys
import unittest

ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "development" / "bis"))
import build  # noqa: E402


class BisDataTests(unittest.TestCase):
    def test_generated_files_are_current(self):
        run = subprocess.run([sys.executable, str(ROOT / "development/bis/build.py"), "--check"],
                             capture_output=True, text=True)
        self.assertEqual(run.returncode, 0, run.stderr)

    def test_every_guide_has_a_dated_page_for_every_spec(self):
        for name, pages in build.GUIDES.values():
            for spec in build.SPECS:
                url, date = pages[spec]
                self.assertIn("/wow-forever/" if "wowhead" not in url else "/forever/", url)
                self.assertRegex(date, r"^2026-\d\d-\d\d$")

    def test_ranked_items_were_checked(self):
        for spec in build.SPECS:
            for slot, ranked in build.rows(spec):
                for item, _, cited in ranked:
                    facts = build.ITEMS[item]
                    self.assertTrue(facts["name"] and facts["source"] and facts["stats"] and cited, item)
                    self.assertLessEqual(facts["level"], 60)
                    if slot == "Weapon (2H)":
                        self.assertGreater(facts["dps"], 0)
                    if facts["bind"] == "BoE":
                        self.assertIn("AH", facts["method"], facts["name"])

    def test_scoring_matches_the_documented_rule(self):
        self.assertEqual([build.points(n) for n in range(1, 9)], [10, 7, 6, 5, 4, 3, 2, 2])
        item, score, cited = build.consensus("Cat", "Hands")[0]
        self.assertEqual((item, score, len(cited)), (19049, 44, 5))


if __name__ == "__main__":
    unittest.main()
