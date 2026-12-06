#!/usr/bin/env bash
# Walks the overworld between the main-quest hubs (see src/dev/world_test.rb).
# Build the overworld approaches first:
#   bash tools/datatool.sh tools/data/make_overworld.rb
#   bash tools/datatool.sh tools/data/carve_overworld_roads.rb
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
rm -f logs/autotest.log logs/error.log
echo world > logs/autotest.flag
timeout 600 ./Game.exe test
code=$?
rm -f logs/autotest.flag
cat logs/autotest.log 2>/dev/null
if [ -f logs/error.log ]; then echo "--- error.log ---"; cat logs/error.log; exit 1; fi
[ $code -eq 124 ] && { echo "TIMED OUT (keep the game window focused)"; exit 1; }
grep -q "WORLD PASS" logs/autotest.log
