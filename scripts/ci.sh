#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
python3 -m py_compile scripts/validate_package.py
python3 scripts/validate_package.py
