import pandas as pd

def add_indicators(frame, fast_ema, slow_ema, rsi_period, atr_period):
    required = {"open", "high", "low", "close"}
    if not required.issubset(frame.columns):
        raise ValueError(f"Missing OHLC columns: {required - set(frame.columns)}")
    d = frame.copy()
    d["ema_fast"] = d.close.ewm(span=fast_ema, adjust=False).mean()
    d["ema_slow"] = d.close.ewm(span=slow_ema, adjust=False).mean()
    delta = d.close.diff()
    gain, loss = delta.clip(lower=0), -delta.clip(upper=0)
    ag = gain.ewm(alpha=1/rsi_period, adjust=False, min_periods=rsi_period).mean()
    al = loss.ewm(alpha=1/rsi_period, adjust=False, min_periods=rsi_period).mean()
    rs = ag / al.replace(0, float("nan"))
    d["rsi"] = 100 - 100/(1+rs)
    d.loc[(al == 0) & (ag > 0), "rsi"] = 100
    d.loc[(al == 0) & (ag == 0), "rsi"] = 50
    pc = d.close.shift(1)
    tr = pd.concat([d.high-d.low, (d.high-pc).abs(), (d.low-pc).abs()], axis=1).max(axis=1)
    d["atr"] = tr.ewm(alpha=1/atr_period, adjust=False, min_periods=atr_period).mean()
    return d

def build_signal(d, cfg):
    if len(d) < 2:
        return None
    p, c = d.iloc[-2], d.iloc[-1]
    vals = [p.ema_fast, p.ema_slow, c.ema_fast, c.ema_slow, c.rsi, c.atr]
    if any(pd.isna(v) for v in vals) or c.atr <= 0:
        return None
    up = p.ema_fast <= p.ema_slow and c.ema_fast > c.ema_slow
    down = p.ema_fast >= p.ema_slow and c.ema_fast < c.ema_slow
    if up and cfg["long_rsi_min"] <= c.rsi <= cfg["long_rsi_max"]:
        side = "BUY"
    elif down and cfg["short_rsi_min"] <= c.rsi <= cfg["short_rsi_max"]:
        side = "SELL"
    else:
        return None
    stop = float(c.atr) * float(cfg["atr_stop_multiplier"])
    return {"direction": side, "bar_time": str(c.get("time", "")), "atr": float(c.atr),
            "stop_distance": stop, "target_distance": stop*float(cfg["reward_risk_ratio"]),
            "rsi": float(c.rsi)}
