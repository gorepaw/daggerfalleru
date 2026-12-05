#!/usr/bin/env bash
# Runs a data script inside the game (see src/dev/data_tool.rb). Editor must be closed.
#   bash tools/datatool.sh tools/data/<script>.rb
cd "$(dirname "$0")/.." || exit 1
[ -f "$1" ] || { echo "usage: $0 tools/data/<script>.rb"; exit 1; }
mkdir -p logs
rm -f logs/datatool.log
echo "$1" > logs/datatool.flag
timeout 60 ./Game.exe
code=$?
rm -f logs/datatool.flag
cat logs/datatool.log 2>/dev/null
[ $code -eq 124 ] && { echo "TIMED OUT"; exit 1; }
grep -q "DATATOOL OK" logs/datatool.log
