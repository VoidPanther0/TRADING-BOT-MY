# Jamal Trading Bot

**Jamal v1 is a native MetaTrader 5 Expert Advisor written in MQL5.** It runs inside the MT5 terminal. Python is not required for the current version and will be considered as a separate future implementation.

> **Risk warning:** Automated trading can lose money quickly. Jamal is experimental software for testing. It does not promise profits, a win rate, or capital protection. Use a demo account only.

## Current platform

| Component | v1 status |
|---|---|
| MetaTrader 5 Expert Advisor | **Current implementation** |
| Language | MQL5 |
| Runs inside | MetaTrader 5 desktop terminal |
| Python integration | Future version, not required now |
| Broker connection | Managed by the MT5 terminal |
| Default execution | Signals/status only; order execution disabled by default |
| Live-account trading | Blocked by the EA |

## What is included

- Native `mt5/JamalEA.mq5` Expert Advisor.
- EMA fast/slow crossover with RSI confirmation.
- ATR-based stop loss and risk/reward take profit.
- Risk-based lot sizing using broker symbol calculations.
- Maximum spread and maximum open-position checks.
- Daily equity-loss guard.
- On-chart status panel with account mode, signal state and risk status.
- Demo-account-only execution, requiring an explicit EA input opt-in.
- No external Python runtime, API key, cloud service or AI provider required.

## Install

1. Install MetaTrader 5 from your broker.
2. Open MT5 and sign in to a **demo account**.
3. In MT5, choose **File → Open Data Folder**.
4. Open `MQL5/Experts` and copy `mt5/JamalEA.mq5` there.
5. Open MetaEditor, open `JamalEA.mq5`, and press **F7** to compile.
6. Return to MT5, refresh Navigator → Expert Advisors, and attach JamalEA to a chart.
7. Keep `InpEnableDemoOrders=false` for signal-only testing first.

See [MT5 installation and usage](docs/MT5_INSTALLATION.md) for the full setup and input explanations.

## Initial strategy defaults

- Fast EMA: 20
- Slow EMA: 50
- RSI: 14
- ATR: 14
- Timeframe: the chart timeframe where the EA is attached
- Stop distance: 2 × ATR, adjusted if broker stop-level minimum requires more distance
- Take profit: 1.5 × stop distance
- Risk per trade: 0.25% of equity
- Daily equity loss limit: 1%
- Maximum Jamal positions: 2
- Maximum spread: 50 points

These are example settings, not optimized or proven profitable. Broker symbols, contract sizes, tick values, stop levels, volume steps and execution policies differ. Attach the EA separately to each instrument/timeframe you want it to monitor. Check broker-specific symbol names such as suffixes.

## Demo execution safety

The EA refuses to place orders unless all of these are true:

1. The connected MT5 account is a demo account.
2. The EA input `InpEnableDemoOrders` is explicitly set to `true`.
3. The daily loss guard, spread filter, position limit and sizing checks pass.

Keep the input false until you have inspected the chart signals and tested the EA in Strategy Tester. The EA does not provide a live-trading mode.

## Current limitations

- No historical performance claim or validated profitable strategy.
- No built-in cloud dashboard, AI provider, remote control or notifications.
- No automatic multi-symbol scanner from one chart; attach an instance to each chart.
- No Python code is part of the active v1 implementation.
- Broker-specific execution and symbol behavior still require demo verification.
- Unit tests or successful compilation do not prove profitability or execution reliability.

## Roadmap

1. **v1.0:** Native MT5 EA, demo-only order guard, strategy, risk controls and on-chart status.
2. **v1.1:** Backtesting reports and parameter validation.
3. **v1.2:** Multi-symbol monitoring, improved trade management and alerts.
4. **v1.3:** Optional AI analysis that cannot override deterministic risk controls.
5. **Future separate project:** Python version for users who prefer a Python workflow. It will not be a dependency of the MT5 EA.

## Repository structure

```text
TRADING-BOT-MY/
├── mt5/
│   └── JamalEA.mq5
├── docs/
│   └── MT5_INSTALLATION.md
├── README.md
├── AGENDA.md
├── CLOUD_TEMPLATE.md
└── LICENSE
```

## License

See [LICENSE](LICENSE). It is a custom source-available draft, not an OSI-approved open-source license. Public visibility does not automatically grant permission to redistribute or sell the code. Obtain legal review before commercial distribution.

## Disclaimer

Jamal is software for development, research and testing, not financial or investment advice. You are responsible for testing, configuration, broker compliance and all trading decisions. Past performance does not guarantee future results.
