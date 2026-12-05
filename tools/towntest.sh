#!/usr/bin/env bash
# Plays through Gothway Garden automatically (see src/dev/town_test.rb).
# Build the map first: bash tools/datatool.sh tools/data/make_gothway.rb
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
rm -f logs/autotest.log logs/error.log logs/town_*.png
echo town > logs/autotest.flag
timeout 600 ./Game.exe test
code=$?
rm -f logs/autotest.flag
cat logs/autotest.log 2>/dev/null
if [ -f logs/error.log ]; then echo "--- error.log ---"; cat logs/error.log; exit 1; fi
[ $code -eq 124 ] && { echo "TIMED OUT (keep the game window focused)"; exit 1; }
grep -q "TOWN PASS" logs/autotest.log
