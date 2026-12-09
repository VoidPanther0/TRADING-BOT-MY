# Jamal Trading Bot

**Jamal v1 is a demo-first automated trading project for MetaTrader 5.** It ships two implementations that share the same example strategy and risk rules:

- **Native MT5 Expert Advisor** (`mt5/JamalEA.mq5`, MQL5) that runs inside the MT5 terminal. Python is not required for the EA.
- **Python 3.11 application baseline** (`python/src/jamal`) for Windows with a locally installed MT5 terminal, including YAML config, logging and unit tests.

> **Risk warning:** Automated trading can lose money quickly. Jamal is experimental software for testing. It does not promise profits, a win rate, or capital protection. Use a demo account only.

## Current platform

| Component | v1 status |
|---|---|
| MetaTrader 5 Expert Advisor | **Native MQL5 implementation** (`mt5/JamalEA.mq5`) |
| Language | MQL5 for the EA; Python 3.11 for the application baseline |
| Runs inside | MetaTrader 5 desktop terminal |
| Python integration | Optional separate baseline; not required by the EA |
| Broker connection | Managed by the MT5 terminal |
| Default execution | Dry-run/signals only; order execution disabled by default |
| Live-account trading | Blocked by both implementations |

## What is included

### MT5 Expert Advisor

- Native `mt5/JamalEA.mq5` Expert Advisor.
- EMA fast/slow crossover with RSI confirmation.
- Supports **M1, M5 and M15 only**. The EA rejects other chart periods.
- ATR-based stop loss and risk/reward take profit.
- Risk-based lot sizing using broker symbol calculations.
- Maximum spread and maximum open-position checks.
- Daily equity-loss guard.
- On-chart status panel with account mode, signal state and risk status.
- Demo-account-only execution, requiring an explicit EA input opt-in.

### Python baseline

- Windows + locally installed MT5 terminal connection.
- Demo-account verification. Non-demo accounts are rejected.
- Dry-run by default; demo orders require both CLI and config opt-in.
- EMA(20/50) crossover + RSI(14) filter + ATR(14) stop/target example.
- Python timeframe validation permits M1, M5 and M15 only.
- Risk-based lot estimate using broker tick specifications.
- Spread, max-position and daily equity-loss guards.
- Configurable symbols: EURUSD, XAUUSD, US30, XAGUSD.
- YAML config, local logs, unit tests and Windows GitHub Actions workflow.

No external Python runtime, API key, cloud service or AI provider is required for the MT5 EA.

## Requirements

- Windows 10/11, Python 3.11 64-bit (only for the Python baseline).
- MetaTrader 5 desktop terminal installed and logged into a **demo account**.
- Broker symbols enabled in Market Watch.

## Install: MT5 Expert Advisor

1. Install MetaTrader 5 from your broker.
2. Open MT5 and sign in to a **demo account**.
3. In MT5, choose **File → Open Data Folder**.
4. Open `MQL5/Experts` and copy `mt5/JamalEA.mq5` there.
5. Open MetaEditor, open `JamalEA.mq5`, and press **F7** to compile.
6. Return to MT5, refresh Navigator → Expert Advisors, and attach JamalEA to a chart.
7. Keep `InpEnableDemoOrders=false` for signal-only testing first.

See [MT5 installation and usage](mt5/docs/MT5_INSTALLATION.md) for the full setup and input explanations.

## Install: Python baseline

The Python project lives in `python/`; run these commands from that folder.

```powershell
cd python
py -3.11 -m venv .venv
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
Copy-Item config\config.example.yaml config\config.yaml
$env:PYTHONPATH="src"
```

Edit `config/config.yaml` with your broker's exact symbol names and optional terminal path.

### First run: read-only scan

```powershell
python -m jamal --config config/config.yaml --dry-run --once
```

### Demo execution: Python baseline

Only after reviewing all risk settings, set `trading.demo_execution_enabled: true` in your private config, then run:

```powershell
python -m jamal --config config/config.yaml --demo --once
```

For continuous demo scanning, remove `--once`. Stop with Ctrl+C. The bot rejects non-demo accounts. **Live trading is not implemented.**

## Initial strategy defaults

Example parameters shared by both implementations:

- Fast EMA: 20
- Slow EMA: 50
- RSI: 14
- ATR: 14
- Timeframe: M1, M5 or M15 only. The EA uses its attached chart timeframe; Python uses strategy.timeframe.
- Stop distance: 2 × ATR, adjusted if broker stop-level minimum requires more distance
- Take profit: 1.5 × stop distance
- Risk per trade: 0.25% of equity
- Daily equity loss limit: 1%
- Maximum Jamal positions: 2
- Maximum spread: 50 points

These are example settings, not optimized or proven profitable. Broker symbols, contract sizes, tick values, stop levels, volume steps and execution policies differ. Attach the EA separately to each instrument/timeframe you want it to monitor. Unsupported chart periods are rejected. Check broker-specific symbol names such as suffixes.

## Demo execution safety

Both implementations refuse to place orders unless all of these are true:

1. The connected MT5 account is a demo account.
2. Execution is explicitly enabled: `InpEnableDemoOrders=true` for the EA, or `--demo` plus `trading.demo_execution_enabled: true` for the Python baseline.
3. The daily loss guard, spread filter, position limit and sizing checks pass.

Keep execution disabled until you have inspected the chart signals and tested on demo. Neither implementation provides a live-trading mode.

## Tests

```powershell
cd python
$env:PYTHONPATH="src"
python -m unittest discover -s tests -v
```

## Current limitations

- No historical performance claim or validated profitable strategy.
- No built-in cloud dashboard, AI provider, remote control or notifications.
- No automatic multi-symbol scanner from one chart; attach an instance to each chart.
- Broker-specific execution and symbol behavior still require demo verification.
- Unit tests or successful compilation do not prove profitability or execution reliability.
- MT5 Python integration is Windows-specific and requires a local terminal.
- The daily risk-state JSON is local and not tamper-proof.

## Roadmap

1. **v1.0:** Native MT5 EA and Python demo-first baseline, demo-only guards, example strategy, risk controls, logs, tests and status panel.
2. **v1.1:** Backtesting and reporting: historical data import with realistic spread, commission, swap and slippage; parameter validation; out-of-sample and walk-forward testing.
3. **v1.2:** Monitoring and trade management: multi-symbol monitoring, local dashboard, notifications, alerts, restart and connection recovery tests.
4. **v1.3:** Optional AI analysis via provider-neutral adapters (for example NVIDIA NIM, OpenRouter, OpenAI, DeepSeek). AI may explain or summarize signals only and cannot override deterministic risk controls.
5. **v1.4:** Packaging and operations: installer, VPS guide, health monitoring, release automation and operational security review.

## Repository structure

```text
TRADING-BOT-MY/
├── mt5/                    # MetaTrader 5 Expert Advisor
│   ├── JamalEA.mq5
│   └── docs/
│       └── MT5_INSTALLATION.md
├── python/                 # Python baseline application
│   ├── src/jamal/
│   ├── tests/
│   ├── config/
│   ├── docs/
│   ├── run_demo.bat
│   ├── pyproject.toml
│   └── requirements.txt
├── .github/
├── README.md
├── AGENDA.md
├── CLOUD_TEMPLATE.md
└── LICENSE
```

## Docs

- [Installation (Python baseline)](python/docs/INSTALLATION.md)
- [MT5 installation and usage](mt5/docs/MT5_INSTALLATION.md)
- [Architecture](python/docs/ARCHITECTURE.md)
- [Strategy specification](python/docs/STRATEGY_SPEC.md)
- [Risk policy](python/docs/RISK_POLICY.md)
- [Testing checklist](python/docs/TESTING.md)
- [Project agenda](AGENDA.md)
- [Cloud/provider planning template](CLOUD_TEMPLATE.md)

## License

See [LICENSE](LICENSE). It is a custom source-available draft, not an OSI-approved open-source license. Public visibility does not automatically grant permission to redistribute or sell the code. Obtain legal review before commercial distribution.

## Disclaimer

Jamal is software for development, research and testing, not financial or investment advice. You are responsible for testing, configuration, broker compliance and all trading decisions. Past performance does not guarantee future results.
