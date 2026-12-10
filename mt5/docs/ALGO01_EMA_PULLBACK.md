# FONIX Algo01: EMA Pullback Scalper

## Status
- Source created: yes
- MetaEditor compilation: not run in this environment
- Strategy Tester backtest: not run
- Profitability: unknown; no performance claim is made
- Execution: demo account only; signal-only by default

## Strategy
Runs only on EURUSD M5. EMA 9/21 define trend direction. A valid entry requires:
- Fast EMA above/below slow EMA and sloping in the same direction.
- Latest fully closed candle to pull back through/near EMA 9.
- Bullish candle close above the previous candle high for BUY, or bearish close below the previous candle low for SELL.
- ATR(14) is used for stop distance. TP defaults to 1.5R.

Signals use closed candles only. No intrabar signal repainting or future-bar access is used.

## Fixed configuration
- Volume: exactly 0.01 lots. Initialization rejects a changed lot input or broker volume constraints that cannot represent 0.01.
- Balanced: maximum 3 positions; daily loss limit default 2%.
- Aggressive: maximum 6 positions; daily loss limit default 3%; runtime drawdown guard default 5%.
- ATR stop multiplier: 1.8.
- Break-even: enabled at 1R.
- Trailing stop: enabled after 1.2R, using ATR(14).
- Spread limit: 20 points.
- Martingale, grid and averaging: not implemented.
- Emergency stop: input switch blocks new entries.

## Safety and account behavior
- Orders are disabled by default. Set `InpEnableDemoOrders=true` only on an MT5 demo account.
- Non-demo accounts are blocked in code.
- Hedging accounts can hold multiple positions up to the selected limit. Netting accounts can hold only one aggregate position per symbol; the EA blocks interference with a position owned by another magic number.
- One entry maximum per closed M5 candle.
- Existing positions continue to be managed by break-even/trailing logic even when new entries are blocked.
- Daily baseline is stored in terminal Global Variables by account, magic number and server date.
- Runtime maximum drawdown is tracked from the time the EA is attached. It is not a historical account-level maximum drawdown.

## Performance panel
The EA reads closed deals from MT5 history filtered by symbol and magic number. It displays closed trade count, wins/losses, win rate, net result, profit factor, average result, BUY/SELL counts and wins, and maximum observed runtime drawdown. Broker history availability and commission reporting affect these figures. Validate the report against Strategy Tester results.

## Installation
1. In MT5, open **File → Open Data Folder**.
2. Copy `mt5/Algo01_EMA_Pullback.mq5` into `MQL5/Experts/`.
3. Press F4 to open MetaEditor.
4. Open the file and press F7.
5. Return to MT5, refresh Navigator, then attach to EURUSD M5.
6. Leave `InpEnableDemoOrders=false` for initial signal-only checks.

## Backtesting checklist
1. Open Strategy Tester (Ctrl+R), select Algo01 and EURUSD M5.
2. Use the same date range and tick model for later algorithm comparisons.
3. Configure realistic variable spread, commission, swap and execution delay/slippage.
4. Run Balanced and Aggressive as separate passes.
5. Reserve a later, untouched period for out-of-sample testing.
6. Record net profit, profit factor, maximum equity drawdown, trade count, average trade, BUY/SELL breakdown and costs.
7. Export the report and compare it with the EA's on-chart statistics.

## Known limitations to resolve during validation
- Broker symbols with suffixes (for example EURUSD.a) are rejected by the exact symbol check.
- The Balanced/Aggressive position caps are meaningful on hedging accounts; a netting account has one aggregate EURUSD position.
- Runtime drawdown tracking starts when the EA is attached and resets when it is reinitialized.
- Commission/swap attribution depends on broker history records.
- MetaEditor compilation, broker execution and backtest behavior remain unverified. No .ex5 file is included.
