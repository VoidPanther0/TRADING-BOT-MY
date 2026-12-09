# Jamal Baseline Strategy

This is a transparent example strategy for software testing. It is not a proven profitable strategy.

## Defaults
- Timeframes: M1, M5 and M15 only (default M15)
- Fast/slow EMA: 20 / 50
- RSI and ATR periods: 14
- Long RSI confirmation: 52 to 68
- Short RSI confirmation: 32 to 48
- Stop distance: 2 × ATR
- Target distance: 1.5 × stop distance

## Long
On the last fully closed candle, fast EMA crosses from at/below slow EMA to above it, and RSI is within the configured long range.

## Short
On the last fully closed candle, fast EMA crosses from at/above slow EMA to below it, and RSI is within the configured short range.

## Execution
The signal uses closed-candle data. Entry uses current ask for BUY and bid for SELL. SL and TP distances use ATR from the signal candle. Broker stop levels, market status, volume rules and order filling policy can still reject an order.

No martingale, grid, averaging down, AI trade authorization, or guaranteed win-rate claims are part of this strategy. Validate each symbol independently with spread, commission, swap, slippage, out-of-sample and walk-forward testing.
