# FONIX: 10 Independent MT5 Expert Advisors

All ten EAs are separate .mq5 files. Each has its own OnInit, OnTick, indicator handles, signal rules, Magic Number, position management, risk guards and statistics panel. No EA includes or calls another EA.

## Source files

| ID | File | Independent signal logic |
|---|---|---|
| 01 | Algo01_EMA_Pullback.mq5 | EMA 9/21 trend pullback and candle confirmation |
| 02 | Algo02_RSI_Reversal.mq5 | RSI 7 exit from oversold/overbought plus reversal candle |
| 03 | Algo03_MACD_Momentum.mq5 | MACD 12/26/9 crossover and growing histogram |
| 04 | Algo04_Bollinger_Breakout.mq5 | Bollinger 20/2 close outside band and band expansion |
| 05 | Algo05_ATR_Range_Breakout.mq5 | ATR-based range breakout with momentum candle |
| 06 | Algo06_ADX_Trend_Rider.mq5 | ADX 14 strength and +DI/-DI direction |
| 07 | Algo07_Stochastic_Reversal.mq5 | Stochastic 5/3/3 crossover at an extreme plus candle |
| 08 | Algo08_Donchian_Breakout.mq5 | Close outside prior 20-bar Donchian high/low |
| 09 | Algo09_Ichimoku_Trend.mq5 | Tenkan/Kijun cross, cloud and price confirmation |
| 10 | Algo10_Support_Resistance.mq5 | Confirmed swing level break followed by retest candle |

## Common configuration

- Symbol/timeframe: EURUSD M5. The EA rejects other chart symbols/timeframes.
- Fixed volume: exactly 0.01 lots. It does not size up or compound. If broker volume rules cannot represent 0.01, the order is blocked.
- Balanced: maximum 3 positions and default 2% daily equity-loss guard.
- Aggressive: maximum 6 positions, default 3% daily loss guard and 5% runtime peak-to-equity drawdown guard.
- ATR(14) stop, default 1.8 ATR; configurable TP at default 1.5R.
- Break-even at 1R and ATR trailing after 1.2R by default.
- Spread filter, deviation setting, emergency stop and duplicate-per-bar protection.
- Martingale, grid and averaging are not implemented.
- All EAs default to signal-only. Order submission requires explicit opt-in and a DEMO account.

Risk mode changes position capacity and protective limits, not lot size or signal criteria. On a netting account, MT5 aggregates positions by symbol, so the 3/6 independent-position caps cannot operate as separate simultaneous EURUSD tickets. The EAs block a foreign-magic netting position to avoid modifying another strategy's exposure.

## Install

For each EA independently:
1. In MT5 choose File → Open Data Folder.
2. Open MQL5/Experts.
3. Copy the chosen .mq5 file from this repository into that folder.
4. Press F4 to open MetaEditor, open the file and press F7.
5. Return to MT5, refresh Navigator, and attach the EA to EURUSD M5.
6. Keep InpEnableDemoOrders=false for initial signal-only checks.

Each EA has a distinct default Magic Number. Do not change two EAs to the same Magic Number if they may run on the same account.

## Testing protocol

Use identical tester settings for every EA:
1. Strategy Tester, EURUSD, M5, same exact date range.
2. Use the most accurate available tick model.
3. Set realistic variable spread, commission, swap and execution delay/slippage.
4. Run Balanced and Aggressive separately.
5. Keep a chronological in-sample period and a later untouched out-of-sample period.
6. Record net profit after costs, profit factor, maximum equity drawdown, total closed trades, average trade, win rate, BUY/SELL performance and exposure.
7. Check that trade count is large enough to be meaningful. A high win rate alone is not evidence of an edge.
8. Export the tester report for each run. Rank using out-of-sample risk-adjusted metrics and consistency, not gross profit alone.

## Validation status

The files have been committed to the branch, but MetaEditor is not available in this GitHub environment. Therefore compilation, warnings, Strategy Tester runs, broker execution and profitability are NOT verified. No .ex5 binaries or fabricated performance numbers are included. Treat all ten as development candidates until they compile and pass demo/out-of-sample testing.

The on-chart statistics are reconstructed from MT5 deal history for the EA's Magic Number and symbol. Partial exits can be represented as separate exit deals, so use the Strategy Tester report as the authoritative closed-position performance report. Runtime drawdown tracking begins when an EA instance is initialized and is not a historical account maximum drawdown.