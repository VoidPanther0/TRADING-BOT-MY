from pathlib import Path
import yaml

class ConfigError(ValueError):
    pass

def load_config(path):
    p = Path(path)
    if not p.is_file():
        raise ConfigError(f"Config not found: {p}. Copy config/config.example.yaml to config/config.yaml.")
    try:
        cfg = yaml.safe_load(p.read_text(encoding="utf-8"))
    except yaml.YAMLError as exc:
        raise ConfigError(f"Invalid YAML: {exc}") from exc
    if not isinstance(cfg, dict):
        raise ConfigError("Config root must be a mapping.")
    for key in ("app", "mt5", "trading", "symbols", "strategy", "risk", "runtime"):
        if key not in cfg:
            raise ConfigError(f"Missing config section: {key}")
    if not isinstance(cfg["symbols"], list) or not cfg["symbols"]:
        raise ConfigError("symbols must be a non-empty list.")
    s, r = cfg["strategy"], cfg["risk"]
    if s["fast_ema"] >= s["slow_ema"]:
        raise ConfigError("fast_ema must be smaller than slow_ema.")
    if not 0 < r["risk_per_trade_percent"] <= 1:
        raise ConfigError("risk_per_trade_percent must be > 0 and <= 1.")
    if not 0 < r["max_daily_equity_loss_percent"] <= 5:
        raise ConfigError("max_daily_equity_loss_percent must be > 0 and <= 5.")
    return cfg
