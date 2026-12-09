import math

def calculate_volume(balance, risk_percent, entry_price, stop_price, tick_size, tick_value,
                     volume_min, volume_max, volume_step, configured_max_volume):
    vals = [balance, risk_percent, entry_price, stop_price, tick_size, tick_value,
            volume_min, volume_max, volume_step]
    if any(not math.isfinite(float(v)) for v in vals):
        return 0.0
    if balance <= 0 or risk_percent <= 0 or tick_size <= 0 or tick_value <= 0:
        return 0.0
    if volume_step <= 0 or volume_min <= 0 or volume_max < volume_min:
        return 0.0
    ticks = abs(entry_price-stop_price)/tick_size
    if ticks <= 0:
        return 0.0
    loss_per_lot = ticks*tick_value
    raw = (balance*risk_percent/100)/loss_per_lot
    cap = min(volume_max, configured_max_volume)
    if cap < volume_min:
        return 0.0
    lots = min(math.floor(raw/volume_step + 1e-10)*volume_step, cap)
    if lots < volume_min:
        return 0.0
    precision = max(0, min(8, len(str(volume_step).split(".")[-1].rstrip("0"))))
    return round(lots, precision)

def daily_loss_exceeded(start_equity, current_equity, limit_percent):
    if start_equity <= 0 or limit_percent <= 0:
        return True
    loss = max(0.0, (start_equity-current_equity)/start_equity*100)
    return loss >= limit_percent
