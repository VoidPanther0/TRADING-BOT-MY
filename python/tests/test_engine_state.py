import json
import tempfile
import unittest
from datetime import datetime, timezone
from pathlib import Path
from types import SimpleNamespace

from jamal.engine import JamalEngine


class DailyRiskStateTests(unittest.TestCase):
    def make_engine(self, state_path):
        return JamalEngine({"runtime": {"state_file": str(state_path)}}, object())

    def make_account(self):
        return SimpleNamespace(login=123456, server="Demo-Server", equity=1000.0)

    def test_corrupt_state_fails_closed_without_overwriting_file(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "daily_state.json"
            original = "{broken json"
            path.write_text(original, encoding="utf-8")
            engine = self.make_engine(path)
            with self.assertRaisesRegex(RuntimeError, "unreadable"):
                engine.daily_start(self.make_account())
            self.assertEqual(path.read_text(encoding="utf-8"), original)

    def test_same_day_baseline_is_preserved(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "daily_state.json"
            today = datetime.now(timezone.utc).date().isoformat()
            path.write_text(json.dumps({
                "date": today, "account": "123456@Demo-Server", "start_equity": 950.0
            }), encoding="utf-8")
            baseline = self.make_engine(path).daily_start(self.make_account())
            self.assertEqual(baseline, 950.0)

    def test_missing_state_creates_new_baseline(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "nested" / "daily_state.json"
            baseline = self.make_engine(path).daily_start(self.make_account())
            self.assertEqual(baseline, 1000.0)
            self.assertTrue(path.is_file())
            self.assertFalse(path.with_suffix(".json.tmp").exists())


if __name__ == "__main__":
    unittest.main()
