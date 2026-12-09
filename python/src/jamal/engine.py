import json
import logging
import time
from datetime import datetime, timezone
from pathlib import Path

from .indicators import add_indicators, build_signal
from .risk import calculate_volume, daily_loss_exceeded

def setup_logging(level, log_file):
    p = Path(log_file)
    p.parent.mkdir(parents=True, exist_ok=True)
    logging.basicConfig(level=getattr(logging, level.upper(), logging.INFO),
        format="%(asctime)s %(levelname)s %(message)s",
        handlers=[logging.StreamHandler(), logging.FileHandler(p, encoding="utf-8")],
        force=True)

class JamalEngine:
    def __init__(self, cfg, adapter, dry_run=True):
        self.cfg, self.adapter, self.dry_run = cfg, adapter, dry_run
        self.log = logging.getLogger("jamal")
        self.seen = set()

    def daily_start(self, account):
        p = Path(self.cfg["runtime"]["state_file"])
        p.parent.mkdir(parents=True, exist_ok=True)
        today = datetime.now(timezone.utc).date().isoformat()
        key = f"{account.login}@{account.server}"
        state = {}
        if p.exists():
            try:
                state = json.loads(p.read_text(encoding="utf-8"))
            except (OSError, json.JSONDecodeError) as exc:
                # Never silently reset a damaged same-day risk baseline.
                raise RuntimeError(
                    f"Daily risk state is unreadable ({p}). Stop the bot and inspect this file before continuing."
                ) from exc
            if not isinstance(state, dict):
                raise RuntimeError(f"Daily risk state has an invalid format: {p}")

        if state.get("date") == today and state.get("account") == key:
            try:
                baseline = float(state["start_equity"])
            except (KeyError, TypeError, ValueError) as exc:
                raise RuntimeError(f"Daily risk baseline is invalid in {p}.") from exc
            if baseline <= 0:
                raise RuntimeError(f"Daily risk baseline is non-positive in {p}.")
            return baseline

        baseline = float(account.equity)
        if baseline <= 0:
            raise RuntimeError("Cannot establish daily risk baseline from invalid account equity.")
        state = {"date": today, "account": key, "start_equity": baseline}
        p.parent.mkdir(parents=True, exist_ok=True)
        temp_path = p.with_suffix(p.suffix + ".tmp")
        temp_path.write_text(json.dumps(state, indent=2), encoding="utf-8")
        temp_path.replace(p)
        return baseline

    def scan(self, symbol, account, start_equity):
        cfg, s, r, t = self.cfg, self.cfg["strategy"], self.cfg["risk"], self.cfg["trading"]
        info = self.adapter.ensure_symbol(symbol)
        frame = self.adapter.rates(symbol, s["timeframe"], int(s["bars_required"]))
        data = add_indicators(frame, int(s["fast_ema"]), int(s["slow_ema"]),
                              int(s["rsi_period"]), int(s["atr_period"]))
        signal = build_signal(data, s)
        if signal is None:
            self.log.info("%s: no signal", symbol)
            return
        key = (symbol, signal["bar_time"])
        if key in self.seen:
            return
        self.seen.add(key)
        tick = self.adapter.mt5.symbol_info_tick(symbol)
        if tick is None:
            self.log.warning("%s: no current tick", symbol)
            return
        buy = signal["direction"] == "BUY"
        entry = float(tick.ask if buy else tick.bid)
        point = float(info.point)
        spread = (float(tick.ask)-float(tick.bid))/point if point else 1e9
        if spread > float(r["max_spread_points"]):
            self.log.warning("%s: spread %.1f exceeds limit", symbol, spread)
            return
        point = float(info.point)
        if point <= 0:
            self.log.warning("%s has invalid point size; skip", symbol)
            return
        min_stop_distance = max(0, int(getattr(info, "trade_stops_level", 0))) * point
        sl_dist = max(float(signal["stop_distance"]), min_stop_distance + point)
        tp_dist = sl_dist * float(s["reward_risk_ratio"])
        digits = int(info.digits)
        sl = round(entry-sl_dist if buy else entry+sl_dist, digits)
        tp = round(entry+tp_dist if buy else entry-tp_dist, digits)
        self.log.info("%s %s entry %.5f RSI %.1f SL %.5f TP %.5f",
                      symbol, signal["direction"], entry, signal["rsi"], sl, tp)
        if self.dry_run:
            self.log.info("%s dry-run: no order sent", symbol)
            return
        if not t["demo_execution_enabled"]:
            self.log.warning("Demo execution is disabled in config.")
            return
        if daily_loss_exceeded(start_equity, float(self.adapter.mt5.account_info().equity),
                               float(r["max_daily_equity_loss_percent"])):
            self.log.error("Daily loss limit reached; order blocked.")
            return
        magic = int(t["magic_number"])
        own = [p for p in self.adapter.positions() if int(p.magic) == magic]
        if len(own) >= int(t["max_open_positions_total"]):
            self.log.warning("Maximum Jamal position count reached.")
            return
        if sum(p.symbol == symbol for p in own) >= int(t["max_open_positions_per_symbol"]):
            self.log.warning("%s already has a Jamal position.", symbol)
            return
        volume = calculate_volume(float(account.balance), float(r["risk_per_trade_percent"]),
            entry, sl, float(info.trade_tick_size),
            float(getattr(info, "trade_tick_value_loss", 0.0) or getattr(info, "trade_tick_value", 0.0)),
            float(info.volume_min), float(info.volume_max), float(info.volume_step),
            float(r["max_volume_lots"]))
        if volume <= 0:
            self.log.warning("%s volume below minimum or invalid; skip", symbol)
            return
        result = self.adapter.send_market_order(symbol, signal["direction"], volume,
            sl, tp, magic, int(t["deviation_points"]))
        self.log.info("%s demo order accepted ticket=%s lots=%s", symbol, result.order, volume)

    def run(self, once=False):
        account = self.adapter.connect()
        try:
            baseline = self.daily_start(account)
            self.log.info("Connected DEMO account %s on %s; balance %.2f equity %.2f",
                          account.login, account.server, account.balance, account.equity)
            while True:
                current = self.adapter.mt5.account_info()
                if current is not None and not daily_loss_exceeded(
                    baseline, float(current.equity),
                    float(self.cfg["risk"]["max_daily_equity_loss_percent"])):
                    for symbol in self.cfg["symbols"]:
                        try:
                            self.scan(symbol, current, baseline)
                        except Exception:
                            self.log.exception("%s scan failed", symbol)
                else:
                    self.log.error("Daily loss guard active or account data unavailable.")
                if once:
                    break
                time.sleep(max(5, int(self.cfg["app"]["poll_seconds"])))
        finally:
            self.adapter.close()
