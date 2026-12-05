#!/usr/bin/env bash
# Plays the Gothway Fighters Guild contracts automatically (see src/dev/guild_test.rb).
# Build the maps first: make_gothway.rb, make_test_room.rb, make_privateers_hold.rb
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
rm -f logs/autotest.log logs/error.log logs/guild_*.png
echo guild > logs/autotest.flag
timeout 600 ./Game.exe test
code=$?
rm -f logs/autotest.flag
cat logs/autotest.log 2>/dev/null
if [ -f logs/error.log ]; then echo "--- error.log ---"; cat logs/error.log; exit 1; fi
[ $code -eq 124 ] && { echo "TIMED OUT (keep the game window focused)"; exit 1; }
grep -q "GUILD PASS" logs/autotest.log
