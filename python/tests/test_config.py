import tempfile
import unittest
from pathlib import Path

import yaml

from jamal.config import ConfigError, load_config


BASE_CONFIG = {
    "app": {"log_level": "INFO", "poll_seconds": 15},
    "mt5": {"terminal_path": "", "timeout_ms": 60000},
    "trading": {
        "demo_execution_enabled": False, "magic_number": 260901,
        "deviation_points": 20, "max_open_positions_total": 2,
        "max_open_positions_per_symbol": 1,
    },
    "symbols": ["EURUSD"],
    "strategy": {
        "timeframe": "M15", "bars_required": 250, "fast_ema": 20,
        "slow_ema": 50, "rsi_period": 14, "atr_period": 14,
        "long_rsi_min": 52, "long_rsi_max": 68,
        "short_rsi_min": 32, "short_rsi_max": 48,
        "atr_stop_multiplier": 2.0, "reward_risk_ratio": 1.5,
    },
    "risk": {
        "risk_per_trade_percent": 0.25,
        "max_daily_equity_loss_percent": 1.0,
        "max_spread_points": 50,
        "max_volume_lots": 0.1,
    },
    "runtime": {"state_file": "data/state.json", "log_file": "logs/jamal.log"},
}


class ConfigTests(unittest.TestCase):
    def load_data(self, data):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "config.yaml"
            path.write_text(yaml.safe_dump(data), encoding="utf-8")
            return load_config(path)

    def test_allowed_timeframes(self):
        for timeframe in ("M1", "M5", "M15", "m1", "m5", "m15"):
            data = {**BASE_CONFIG, "strategy": dict(BASE_CONFIG["strategy"])}
            data["strategy"]["timeframe"] = timeframe
            self.assertIn(self.load_data(data)["strategy"]["timeframe"], ("M1", "M5", "M15"))

    def test_unsupported_timeframe_is_rejected(self):
        data = {**BASE_CONFIG, "strategy": dict(BASE_CONFIG["strategy"])}
        data["strategy"]["timeframe"] = "H1"
        with self.assertRaises(ConfigError):
            self.load_data(data)

    def test_missing_strategy_setting_has_clear_error(self):
        data = {**BASE_CONFIG, "strategy": dict(BASE_CONFIG["strategy"])}
        del data["strategy"]["slow_ema"]
        with self.assertRaisesRegex(ConfigError, "slow_ema"):
            self.load_data(data)


if __name__ == "__main__":
    unittest.main()
