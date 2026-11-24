#!/usr/bin/env bash
# Single verification entry point. Every gate prints its own evidence.
set -euo pipefail
cd "$(dirname "$0")"

echo "== analyze =="
dart analyze lib test tool

echo "== flutter unit tests =="
flutter test

echo "== backend engine tests =="
(cd backend && python3 -m unittest test_engine.py)

echo "== client/backend parity =="
printf 'client  '
dart run tool/parity.dart 2>/dev/null | tail -1
printf 'backend '
(cd backend && python3 -c "import engine as e,json; r=e.make_rng(42); print(json.dumps({'rng42':[round(r(),9) for _ in range(3)]}))")

echo "== verified =="
