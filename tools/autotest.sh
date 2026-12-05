#!/usr/bin/env bash
# Runs the automated battle smoke test (see docs/dev.md). Run from anywhere.
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
rm -f logs/autotest.log logs/error.log
touch logs/autotest.flag
timeout 90 ./Game.exe test
code=$?
rm -f logs/autotest.flag
cat logs/autotest.log 2>/dev/null
if [ -f logs/error.log ]; then echo "--- error.log ---"; cat logs/error.log; exit 1; fi
[ $code -eq 124 ] && { echo "TIMED OUT"; exit 1; }
grep -q -E "CALENDAR FAIL|SKILLS FAIL" logs/autotest.log && { echo "SELF-TEST FAILED"; exit 1; }
grep -q "RESULT: victory" logs/autotest.log
