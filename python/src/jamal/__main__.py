import argparse
import sys

from .config import ConfigError, load_config
from .engine import JamalEngine, setup_logging
from .mt5_adapter import MT5Adapter

def main():
    parser = argparse.ArgumentParser(description="Jamal MT5 demo bot")
    parser.add_argument("--config", default="config/config.yaml")
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--dry-run", action="store_true")
    modes.add_argument("--demo", action="store_true", help="Allow demo orders if local config enables them")
    parser.add_argument("--once", action="store_true")
    args = parser.parse_args()
    try:
        cfg = load_config(args.config)
        setup_logging(cfg["app"]["log_level"], cfg["runtime"]["log_file"])
        if args.demo and not cfg["trading"]["demo_execution_enabled"]:
            raise ConfigError("Demo orders disabled. Set trading.demo_execution_enabled: true after reviewing risk docs.")
        adapter = MT5Adapter(cfg["mt5"].get("terminal_path", ""), cfg["mt5"].get("timeout_ms", 60000))
        JamalEngine(cfg, adapter, dry_run=not args.demo).run(once=args.once)
        return 0
    except (ConfigError, RuntimeError, ValueError) as exc:
        print(f"JAMAL ERROR: {exc}", file=sys.stderr)
        return 2

if __name__ == "__main__":
    raise SystemExit(main())
