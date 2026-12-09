import math


def calculate_volume(balance, risk_percent, entry_price, stop_price, tick_size, tick_value,
                     volume_min, volume_max, volume_step, configured_max_volume):
    vals = [
        balance, risk_percent, entry_price, stop_price, tick_size, tick_value,
        volume_min, volume_max, volume_step, configured_max_volume
    ]
    try:
        if any(not math.isfinite(float(v)) for v in vals):
            return 0.0
        balance, risk_percent = float(balance), float(risk_percent)
        tick_size, tick_value = float(tick_size), float(tick_value)
        volume_min, volume_max = float(volume_min), float(volume_max)
        volume_step, configured_max_volume = float(volume_step), float(configured_max_volume)
        entry_price, stop_price = float(entry_price), float(stop_price)
    except (TypeError, ValueError):
        return 0.0

    if balance <= 0 or risk_percent <= 0 or tick_size <= 0 or tick_value <= 0:
        return 0.0
    if volume_step <= 0 or volume_min <= 0 or volume_max < volume_min:
        return 0.0
    if configured_max_volume <= 0:
        return 0.0

    ticks = abs(entry_price - stop_price) / tick_size
    if ticks <= 0:
        return 0.0

    loss_per_lot = ticks * tick_value
    raw_volume = (balance * risk_percent / 100.0) / loss_per_lot
    cap = min(volume_max, configured_max_volume)

    # Round both the requested volume and the cap down to a broker-valid step.
    allowed_steps = math.floor(cap / volume_step + 1e-10)
    requested_steps = math.floor(raw_volume / volume_step + 1e-10)
    steps = min(allowed_steps, requested_steps)
    lots = steps * volume_step

    if lots < volume_min:
        return 0.0

    step_text = f"{volume_step:.8f}".rstrip("0").rstrip(".")
    precision = len(step_text.split(".")[1]) if "." in step_text else 0
    return round(lots, precision)


def daily_loss_exceeded(start_equity, current_equity, limit_percent):
    try:
        start_equity = float(start_equity)
        current_equity = float(current_equity)
        limit_percent = float(limit_percent)
    except (TypeError, ValueError):
        return True
    if not all(math.isfinite(v) for v in (start_equity, current_equity, limit_percent)):
        return True
    if start_equity <= 0 or limit_percent <= 0:
        return True
    loss = max(0.0, (start_equity - current_equity) / start_equity * 100.0)
    return loss >= limit_percent
