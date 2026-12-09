import unittest
from jamal.risk import calculate_volume, daily_loss_exceeded

class RiskTests(unittest.TestCase):
    def test_volume_is_stepped_and_capped(self):
        v = calculate_volume(10000, 0.25, 1.1, 1.095, 0.00001, 1.0,
                             0.01, 100, 0.01, 0.10)
        self.assertGreaterEqual(v, 0.01)
        self.assertLessEqual(v, 0.10)
        self.assertAlmostEqual(v / 0.01, round(v / 0.01))

    def test_volume_cap_is_rounded_down_to_broker_step(self):
        v = calculate_volume(1000000, 1.0, 1.1, 1.0, 0.00001, 1.0,
                             0.01, 100, 0.01, 0.105)
        self.assertLessEqual(v, 0.105)
        self.assertAlmostEqual(v / 0.01, round(v / 0.01))

    def test_non_finite_inputs_fail_closed(self):
        self.assertEqual(calculate_volume(float("nan"), 0.25, 1.1, 1.0,
                                          0.00001, 1.0, 0.01, 10, 0.01, 0.1), 0.0)

    def test_too_small_risk_returns_zero(self):
        v = calculate_volume(10, 0.01, 1.1, 1.0, 0.00001, 1.0,
                             0.01, 10, 0.01, 0.10)
        self.assertEqual(v, 0.0)

    def test_daily_loss_limit(self):
        self.assertTrue(daily_loss_exceeded(1000, 989, 1.0))
        self.assertFalse(daily_loss_exceeded(1000, 995, 1.0))

if __name__ == "__main__":
    unittest.main()
