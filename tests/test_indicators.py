import unittest
import pandas as pd
from jamal.indicators import add_indicators, build_signal

class IndicatorTests(unittest.TestCase):
    def test_indicators_are_created(self):
        c = [float(100+i) for i in range(100)]
        frame = pd.DataFrame({"open":c, "high":[x+1 for x in c],
                              "low":[x-1 for x in c], "close":c})
        out = add_indicators(frame, 5, 12, 7, 7)
        for name in ("ema_fast", "ema_slow", "rsi", "atr"):
            self.assertIn(name, out.columns)
        self.assertGreater(out.atr.iloc[-1], 0)

    def test_no_cross_means_no_signal(self):
        frame = pd.DataFrame({"ema_fast":[2.0,2.1], "ema_slow":[1.0,1.1],
            "rsi":[55.0,55.0], "atr":[0.5,0.5]})
        cfg = {"long_rsi_min":52, "long_rsi_max":68, "short_rsi_min":32,
            "short_rsi_max":48, "atr_stop_multiplier":2, "reward_risk_ratio":1.5}
        self.assertIsNone(build_signal(frame, cfg))

if __name__ == "__main__":
    unittest.main()
