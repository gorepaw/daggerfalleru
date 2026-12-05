#!/usr/bin/env bash
# Plays through Privateer's Hold automatically (see src/dev/hold_test.rb).
# Build the map first: bash tools/datatool.sh tools/data/make_privateers_hold.rb
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
rm -f logs/autotest.log logs/error.log logs/hold_*.png
echo hold > logs/autotest.flag
timeout 600 ./Game.exe test
code=$?
rm -f logs/autotest.flag
cat logs/autotest.log 2>/dev/null
if [ -f logs/error.log ]; then echo "--- error.log ---"; cat logs/error.log; exit 1; fi
[ $code -eq 124 ] && { echo "TIMED OUT (keep the game window focused)"; exit 1; }
grep -q "HOLD PASS" logs/autotest.log
