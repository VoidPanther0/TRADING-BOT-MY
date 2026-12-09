class MT5Adapter:
    def __init__(self, terminal_path="", timeout_ms=60000):
        try:
            import MetaTrader5 as mt5
        except ImportError as exc:
            raise RuntimeError("MetaTrader5 dependency missing. Install requirements.txt on Windows.") from exc
        self.mt5 = mt5
        self.terminal_path = terminal_path.strip()
        self.timeout_ms = int(timeout_ms)

    def connect(self):
        args = {"timeout": self.timeout_ms}
        if self.terminal_path:
            args["path"] = self.terminal_path
        if not self.mt5.initialize(**args):
            raise RuntimeError(f"MT5 initialize failed: {self.mt5.last_error()}")
        account, terminal = self.mt5.account_info(), self.mt5.terminal_info()
        if account is None or terminal is None or not terminal.connected:
            self.close()
            raise RuntimeError("MT5 terminal is disconnected or account data is unavailable.")
        if account.trade_mode != self.mt5.ACCOUNT_TRADE_MODE_DEMO:
            self.close()
            raise RuntimeError("Jamal v1.0 rejects non-demo accounts. Live trading is unsupported.")
        return account

    def ensure_symbol(self, symbol):
        info = self.mt5.symbol_info(symbol)
        if info is None:
            raise RuntimeError(f"Broker symbol not found: {symbol}")
        if not info.visible and not self.mt5.symbol_select(symbol, True):
            raise RuntimeError(f"Could not select {symbol}: {self.mt5.last_error()}")
        return self.mt5.symbol_info(symbol)

    def rates(self, symbol, timeframe_name, count):
        import pandas as pd
        timeframe_name = str(timeframe_name).upper()
        if timeframe_name not in {"M1", "M5", "M15"}:
            raise ValueError(
                f"Unsupported timeframe '{timeframe_name}'. Allowed values: M1, M5, M15."
            )
        tf = getattr(self.mt5, "TIMEFRAME_" + timeframe_name, None)
        if tf is None:
            raise ValueError(f"MT5 does not expose timeframe: {timeframe_name}")
        raw = self.mt5.copy_rates_from_pos(symbol, tf, 0, count)
        if raw is None or len(raw) < count//2:
            raise RuntimeError(f"Insufficient rates for {symbol}: {self.mt5.last_error()}")
        frame = pd.DataFrame(raw)
        frame["time"] = pd.to_datetime(frame["time"], unit="s", utc=True)
        return frame.iloc[:-1].reset_index(drop=True)

    def positions(self):
        result = self.mt5.positions_get()
        if result is None:
            raise RuntimeError(f"Could not read MT5 positions: {self.mt5.last_error()}")
        return list(result)

    def _filling_mode(self, info):
        # SYMBOL_FILLING_* are bit flags; ORDER_FILLING_* are request enum values.
        flags = int(getattr(info, "filling_mode", 0))
        if flags & int(getattr(self.mt5, "SYMBOL_FILLING_IOC", 2)):
            return self.mt5.ORDER_FILLING_IOC
        if flags & int(getattr(self.mt5, "SYMBOL_FILLING_FOK", 1)):
            return self.mt5.ORDER_FILLING_FOK
        return self.mt5.ORDER_FILLING_RETURN

    def send_market_order(self, symbol, side, volume, sl, tp, magic, deviation):
        info = self.ensure_symbol(symbol)
        tick = self.mt5.symbol_info_tick(symbol)
        if tick is None:
            raise RuntimeError(f"No quote for {symbol}")
        buy = side == "BUY"
        price = tick.ask if buy else tick.bid
        request = {
            "action": self.mt5.TRADE_ACTION_DEAL, "symbol": symbol,
            "volume": float(volume),
            "type": self.mt5.ORDER_TYPE_BUY if buy else self.mt5.ORDER_TYPE_SELL,
            "price": float(price), "sl": round(float(sl), info.digits),
            "tp": round(float(tp), info.digits), "deviation": int(deviation),
            "magic": int(magic), "comment": "Jamal v1.0 demo",
            "type_time": self.mt5.ORDER_TIME_GTC,
            "type_filling": self._filling_mode(info),
        }
        result = self.mt5.order_send(request)
        if result is None:
            raise RuntimeError(f"order_send failed: {self.mt5.last_error()}")
        if result.retcode not in (self.mt5.TRADE_RETCODE_DONE, self.mt5.TRADE_RETCODE_PLACED):
            raise RuntimeError(f"Order rejected: retcode={result.retcode}, comment={result.comment}")
        return result

    def close(self):
        self.mt5.shutdown()
