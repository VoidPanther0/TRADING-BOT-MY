from pathlib import Path
import yaml

ALLOWED_TIMEFRAMES = {"M1", "M5", "M15"}


class ConfigError(ValueError):
    pass


def _require_mapping(cfg, key):
    value = cfg.get(key)
    if not isinstance(value, dict):
        raise ConfigError(f"{key} must be a YAML mapping.")
    return value


def load_config(path):
    p = Path(path)
    if not p.is_file():
        raise ConfigError(
            f"Config not found: {p}. Copy config/config.example.yaml to config/config.yaml."
        )

    try:
        cfg = yaml.safe_load(p.read_text(encoding="utf-8"))
    except yaml.YAMLError as exc:
        raise ConfigError(f"Invalid YAML: {exc}") from exc

    if not isinstance(cfg, dict):
        raise ConfigError("Config root must be a mapping.")

    for key in ("app", "mt5", "trading", "symbols", "strategy", "risk", "runtime"):
        if key not in cfg:
            raise ConfigError(f"Missing config section: {key}")

    for key in ("app", "mt5", "trading", "strategy", "risk", "runtime"):
        _require_mapping(cfg, key)

    if not isinstance(cfg["symbols"], list) or not cfg["symbols"]:
        raise ConfigError("symbols must be a non-empty list.")
    if any(not isinstance(symbol, str) or not symbol.strip() for symbol in cfg["symbols"]):
        raise ConfigError("Every symbol must be a non-empty string.")

    s, r, t, app = cfg["strategy"], cfg["risk"], cfg["trading"], cfg["app"]
    required_strategy = (
        "timeframe", "bars_required", "fast_ema", "slow_ema", "rsi_period",
        "atr_period", "long_rsi_min", "long_rsi_max", "short_rsi_min",
        "short_rsi_max", "atr_stop_multiplier", "reward_risk_ratio"
    )
    required_risk = (
        "risk_per_trade_percent", "max_daily_equity_loss_percent",
        "max_spread_points", "max_volume_lots"
    )
    required_trading = (
        "demo_execution_enabled", "magic_number", "deviation_points",
        "max_open_positions_total", "max_open_positions_per_symbol"
    )
    required_runtime = ("state_file", "log_file")
    for key in required_strategy:
        if key not in s:
            raise ConfigError(f"Missing strategy setting: {key}")
    for key in required_risk:
        if key not in r:
            raise ConfigError(f"Missing risk setting: {key}")
    for key in required_trading:
        if key not in t:
            raise ConfigError(f"Missing trading setting: {key}")
    for key in required_runtime:
        if not isinstance(cfg["runtime"].get(key), str) or not cfg["runtime"][key].strip():
            raise ConfigError(f"runtime.{key} must be a non-empty path.")

    timeframe = str(s["timeframe"]).upper()
    if timeframe not in ALLOWED_TIMEFRAMES:
        raise ConfigError(
            f"Unsupported timeframe '{s['timeframe']}'. Allowed values: M1, M5, M15."
        )
    s["timeframe"] = timeframe

    try:
        fast_ema, slow_ema = int(s["fast_ema"]), int(s["slow_ema"])
        rsi_period, atr_period = int(s["rsi_period"]), int(s["atr_period"])
        bars_required = int(s["bars_required"])
        risk_percent = float(r["risk_per_trade_percent"])
        daily_limit = float(r["max_daily_equity_loss_percent"])
        max_spread = float(r["max_spread_points"])
        max_volume = float(r["max_volume_lots"])
        long_min, long_max = float(s["long_rsi_min"]), float(s["long_rsi_max"])
        short_min, short_max = float(s["short_rsi_min"]), float(s["short_rsi_max"])
        atr_multiplier = float(s["atr_stop_multiplier"])
        reward_risk = float(s["reward_risk_ratio"])
        poll_seconds = int(app.get("poll_seconds", 0))
        max_positions = int(t["max_open_positions_total"])
        max_positions_per_symbol = int(t["max_open_positions_per_symbol"])
        deviation_points = int(t["deviation_points"])
    except (TypeError, ValueError) as exc:
        raise ConfigError("Strategy and risk numeric settings must be valid numbers.") from exc

    if fast_ema <= 0 or slow_ema <= fast_ema:
        raise ConfigError("fast_ema must be positive and smaller than slow_ema.")
    if rsi_period <= 0 or atr_period <= 0:
        raise ConfigError("RSI and ATR periods must be positive.")
    if bars_required < max(slow_ema, rsi_period, atr_period) + 2:
        raise ConfigError("bars_required is too small for the configured indicators.")
    if not 0 < risk_percent <= 1:
        raise ConfigError("risk_per_trade_percent must be > 0 and <= 1.")
    if not 0 < daily_limit <= 5:
        raise ConfigError("max_daily_equity_loss_percent must be > 0 and <= 5.")
    if not (0 <= long_min <= long_max <= 100 and 0 <= short_min <= short_max <= 100):
        raise ConfigError("RSI confirmation ranges must be ordered values between 0 and 100.")
    if atr_multiplier <= 0 or reward_risk <= 0:
        raise ConfigError("ATR stop multiplier and reward/risk ratio must be positive.")
    if max_spread <= 0 or max_volume <= 0:
        raise ConfigError("max_spread_points and max_volume_lots must be positive.")
    if poll_seconds < 5:
        raise ConfigError("app.poll_seconds must be at least 5.")
    if max_positions <= 0 or max_positions_per_symbol <= 0 or deviation_points < 0:
        raise ConfigError("Position limits must be positive and deviation_points cannot be negative.")
    if not isinstance(t.get("demo_execution_enabled"), bool):
        raise ConfigError("trading.demo_execution_enabled must be true or false.")

    return cfg
