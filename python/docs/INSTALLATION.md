# Installation

Supported initial environment: Windows 10/11, Python 3.11 64-bit, local MetaTrader 5 desktop terminal and a broker demo account.

1. Install Python 3.11 and MT5.
2. Open MT5 and log into a DEMO account.
3. Ensure the required broker symbols are visible in Market Watch.
4. Clone the repository and open PowerShell in its folder.
5. Run:

\`\`\`powershell
py -3.11 -m venv .venv
.\\.venv\\Scripts\\Activate.ps1
python -m pip install --upgrade pip
pip install -r requirements.txt
Copy-Item config\\config.example.yaml config\\config.yaml
$env:PYTHONPATH="src"
\`\`\`

6. Edit config/config.yaml. Use exact broker symbol names and optionally set the full terminal path.
7. Run a read-only scan:

\`\`\`powershell
python -m jamal --config config/config.yaml --dry-run --once
\`\`\`

8. Review logs/jamal.log and the MT5 terminal.
9. To place demo orders, set trading.demo_execution_enabled to true after reviewing all risk settings, then run:

\`\`\`powershell
python -m jamal --config config/config.yaml --demo --once
\`\`\`

Remove --once for continuous demo scanning. Stop with Ctrl+C.

The application rejects non-demo accounts. MT5 must be open and connected. Symbol suffixes vary by broker. The MetaTrader5 Python package is Windows-specific. If orders are rejected, inspect MT5 Journal/Experts. Do not remove SL/TP or blindly increase deviation.
