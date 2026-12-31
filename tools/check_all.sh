#!/usr/bin/env bash
# Run every repository check. Usage: tools/check_all.sh <extracted-7.0.0-package-dir>
set -e
cd "$(dirname "$0")/.."
python3 -I tools/check_import.py "$1"
python3 -I tools/check_release.py "$1"
python3 -I tools/check_bot_start.py
for t in tools/check_site.py tools/check_curseforge.py; do [ -f "$t" ] && python3 -I "$t"; done
(cd AetherExchange-Board && python3 -B Checks.py && python3 -B BotChecks.py)
python3 -B tools/check_bot_roles.py
echo "ALL CHECKS PASSED"
