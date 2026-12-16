#!/usr/bin/env bash
set -euo pipefail
adb shell wm size 1080x2160
adb shell wm density 400
adb shell wm size
adb shell wm density
adb shell settings put system font_scale 1.0
sleep 2
adb install probe.apk
adb logcat -c
adb shell am start -W -n io.github.kyosee.venera.test417/io.github.kyosee.venera.MainActivity
for pct in 9 10 99 100; do
  for attempt in {1..40}; do
    adb logcat -d -v raw -s flutter:I > "$RUNNER_TEMP/flutter.txt"
    if grep -q "^PROBE417 $pct " "$RUNNER_TEMP/flutter.txt"; then break; fi
    sleep 1
  done
  if ! grep "^PROBE417 $pct " "$RUNNER_TEMP/flutter.txt" | tail -1 | tee -a measurements.txt; then
    tail -40 "$RUNNER_TEMP/flutter.txt"
    adb logcat -d -b crash | tail -40
    adb exec-out screencap -p > progress-error.png
    exit 1
  fi
  sleep 1
  adb exec-out screencap -p > "progress-$pct.png"
  if [ "$pct" != 100 ]; then adb shell input tap 540 190; fi
done
python3 - <<'PY'
import json
rows = {}
for line in open('measurements.txt'):
    tag, percent, width, boxes = line.split(maxsplit=3)
    assert 200 < float(width) < 432, 'invalid row measurement'
    rows[int(percent)] = json.loads(boxes)
assert list(rows) == [9, 10, 99, 100], rows
assert rows[10][0][1] > rows[9][0][1], 'baseline button did not wrap'
assert rows[10][1][1] > rows[9][1][1], 'baseline history did not move'
for rects in rows.values():
    assert rects[2:] == rows[9][2:], 'button or history moved after the fix'
print('Reproduced the initial shift and confirmed stable geometry after the fix.')
PY
