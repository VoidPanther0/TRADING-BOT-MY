# MT5 Installation and Usage

## Requirements

- Windows with the MetaTrader 5 desktop terminal installed.
- An MT5 broker demo account.
- MetaEditor (installed with the MT5 terminal).
- No Python installation or API key is required.

## Install the Expert Advisor

1. Start MetaTrader 5.
2. Sign in to a **demo account**.
3. Select **File → Open Data Folder**.
4. Open the `MQL5/Experts` folder.
5. Copy `mt5/JamalEA.mq5` from this repository into that folder.
6. In MT5, press F4 to open MetaEditor.
7. Open `JamalEA.mq5` from Navigator and press F7 to compile.
8. Return to MT5 and right-click **Navigator → Expert Advisors → Refresh**.
9. Open a chart and drag JamalEA onto it.

## First run: signal-only

Keep the input `InpEnableDemoOrders=false`. This allows the EA to display signals and status without sending orders. Enable the Strategy Tester, select the EA, symbol and timeframe, and test before any forward test.

The EA supports **M1, M5 and M15 only** and rejects all other chart periods. It reads the chart symbol and chart timeframe. Attach separate instances to separate charts if you want to monitor EURUSD, XAUUSD, US30 or XAGUSD. Confirm the exact symbol spelling in your broker's Market Watch.

## Demo order execution

Only after reviewing the source and testing signal-only mode:

1. Use an MT5 demo account, never a live account.
2. Attach the EA to a chart and open its Inputs.
3. Set `InpEnableDemoOrders=true`.
4. Keep AutoTrading enabled only while actively supervising the demo test.
5. Inspect every order, lot size, stop loss, take profit and MT5 Journal entry.

The EA checks the MT5 account mode and blocks non-demo accounts. This is a software guard, not a substitute for using a demo login and supervising the terminal.

## Main inputs

| Input | Default | Meaning |
|---|---:|---|
| Fast EMA | 20 | Fast EMA period |
| Slow EMA | 50 | Slow EMA period |
| RSI period | 14 | RSI confirmation period |
| ATR period | 14 | ATR stop-distance period |
| ATR stop multiplier | 2.0 | Stop distance multiplier |
| Reward/risk ratio | 1.5 | Take-profit distance divided by stop distance |
| Risk percent | 0.25 | Equity risk estimate per entry |
| Daily loss limit | 1.0% | Blocks new entries after this equity loss |
| Maximum open positions | 2 | Maximum Jamal positions by magic number |
| Maximum spread | 50 points | Blocks entries above this spread |
| Maximum lots | 0.10 | Additional volume cap |
| Enable demo orders | false | Must be explicitly enabled to send demo orders |

## Important behavior and limitations

- Signals are calculated from fully closed candles.
- The EA trades only the chart symbol and timeframe.
- It opens at most one Jamal position per chart symbol and respects the global magic-number position cap.
- The daily baseline is stored as an MT5 terminal global variable. Do not delete terminal global variables during a demo test unless you intentionally want to reset the daily baseline.
- The daily loss guard blocks new entries. It does not automatically close existing positions.
- Broker stop levels, contract specifications, volume steps, filling modes and execution rules vary.
- The initial EMA/RSI/ATR rules are an unvalidated example, not a proven profitable strategy.
- Strategy Tester results need realistic spreads, commissions and slippage. Forward-test on demo over different market conditions.
- Live trading is intentionally unsupported in this release.
