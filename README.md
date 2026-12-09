# Jamal Trading Bot

Jamal v1.0 is a **demo-first Python application for MetaTrader 5**. This branch contains an initial executable baseline with a transparent example strategy, basic risk checks, logging and unit tests. It is not a proven profitable trading system.

> Automated trading can lose money. This software is for development and testing, not financial advice. No return, win rate or capital protection is promised.

## Included in v1.0 baseline
- Windows + locally installed MT5 terminal connection.
- Demo-account verification. Non-demo accounts are rejected.
- Dry-run by default; demo orders require both CLI and config opt-in.
- EMA(20/50) crossover + RSI(14) filter + ATR(14) stop/target example.
- Risk-based lot estimate using broker tick specifications.
- Spread, max-position and daily equity-loss guards.
- Configurable symbols: EURUSD, XAUUSD, US30, XAGUSD.
- YAML config, local logs, unit tests and Windows GitHub Actions workflow.

## Requirements
- Windows 10/11, Python 3.11 64-bit.
- MetaTrader 5 desktop terminal installed and logged into a DEMO account.
- Broker symbols enabled in Market Watch.

## Install
\`\`\`powershell
py -3.11 -m venv .venv
.\\.venv\\Scripts\\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
Copy-Item config\\config.example.yaml config\\config.yaml
$env:PYTHONPATH="src"
\`\`\`
Edit config/config.yaml with your broker's exact symbol names and optional terminal path.

## First run: read-only scan
\`\`\`powershell
python -m jamal --config config/config.yaml --dry-run --once
\`\`\`

## Demo execution
Only after reviewing all risk settings, set trading.demo_execution_enabled to true in your private config, then run:
\`\`\`powershell
python -m jamal --config config/config.yaml --demo --once
\`\`\`
For continuous demo scanning, remove --once. Stop with Ctrl+C. The bot rejects non-demo accounts. **Live trading is not implemented.**

## Strategy
A closed-candle EMA crossover with RSI confirmation. Stop distance is 2 × ATR and target distance is 1.5 × stop distance by default. These are example parameters only and have not been validated for positive expectancy.

## Tests
\`\`\`powershell
$env:PYTHONPATH="src"
python -m unittest discover -s tests -v
\`\`\`

## Docs
- [Installation](docs/INSTALLATION.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Strategy specification](docs/STRATEGY_SPEC.md)
- [Risk policy](docs/RISK_POLICY.md)
- [Testing checklist](docs/TESTING.md)
- [Project agenda](AGENDA.md)
- [Cloud/provider planning template](CLOUD_TEMPLATE.md)

## Not included yet
No dashboard, historical backtester, cloud backend, AI provider, notifications, MQL5 Expert Advisor, mobile app, VPS automation or live execution. MT5 Python integration is Windows-specific and requires a local terminal. Broker filling rules and symbol contract specifications vary. The daily risk-state JSON is local and not tamper-proof. Backtest with realistic spread, commissions, swaps and slippage, then forward-test on demo.

See LICENSE. The current license is a custom source-available draft, not an OSI-approved open-source license. Get legal review before commercial distribution.
