#!/usr/bin/env bash
# Plays through the Phase 2 test room automatically (see src/dev/room_test.rb).
# Build the room first: bash tools/datatool.sh tools/data/make_test_room.rb
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
rm -f logs/autotest.log logs/error.log logs/room_*.png
echo room > logs/autotest.flag
timeout 420 ./Game.exe test
code=$?
rm -f logs/autotest.flag
cat logs/autotest.log 2>/dev/null
if [ -f logs/error.log ]; then echo "--- error.log ---"; cat logs/error.log; exit 1; fi
[ $code -eq 124 ] && { echo "TIMED OUT (keep the game window focused)"; exit 1; }
grep -q "ROOM PASS" logs/autotest.log
