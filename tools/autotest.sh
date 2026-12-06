#!/usr/bin/env bash
# Runs the automated battle smoke test (see docs/dev.md). Run from anywhere.
#   bash tools/autotest.sh            # troops 1 (must win), 11 and 14 (must finish)
#   bash tools/autotest.sh 12 18      # first troop must win, the rest must finish
cd "$(dirname "$0")/.." || exit 1
mkdir -p logs
troops=("$@")
[ ${#troops[@]} -eq 0 ] && troops=(1 11 14)
all=""
first=1
for t in "${troops[@]}"; do
  rm -f logs/autotest.log logs/error.log
  echo "$t" > logs/autotest.flag
  timeout 240 ./Game.exe test
  code=$?
  rm -f logs/autotest.flag
  echo "===== troop $t ====="
  cat logs/autotest.log 2>/dev/null
  all="$all$(cat logs/autotest.log 2>/dev/null)"
  if [ -f logs/error.log ]; then echo "--- error.log ---"; cat logs/error.log; exit 1; fi
  [ $code -eq 124 ] && { echo "TIMED OUT (keep the game window focused)"; exit 1; }
  if [ $first -eq 1 ]; then
    grep -q "RESULT: victory" logs/autotest.log || { echo "troop $t: no victory"; exit 1; }
  else
    grep -q "RESULT:" logs/autotest.log || { echo "troop $t: battle didn't finish"; exit 1; }
  fi
  first=0
done
echo "$all" | grep -q -E "CALENDAR FAIL|SKILLS FAIL|COMBAT FAIL|PARTY FAIL|FACTION FAIL|QUEST FAIL|QGEN FAIL|COMPANION FAIL|CHARACTER FAIL|TOPICS FAIL|CRIME FAIL|ITEMS FAIL|ECON FAIL|MQ FAIL" && { echo "SELF-TEST FAILED"; exit 1; }
exit 0
