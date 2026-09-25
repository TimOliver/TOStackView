#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."

# A caller can select a particular device; otherwise use an installed iPhone on iOS 17+.
SIMULATOR_ID="${SIMULATOR_ID:-$(python3 - <<'PY'
import json
import subprocess

inventory = json.loads(subprocess.check_output(['xcrun', 'simctl', 'list', 'devices', 'available', '-j']))
candidates = []
for runtime, devices in inventory['devices'].items():
    if '.iOS-' not in runtime:
        continue
    version = tuple(int(part) for part in runtime.split('.iOS-')[1].split('-'))
    if version < (17,):
        continue
    for device in devices:
        if device.get('isAvailable') and device['name'].startswith('iPhone'):
            candidates.append((version, device['state'] == 'Booted', device['udid']))
if not candidates:
    raise SystemExit('No available iPhone simulator on iOS 17 or later. Install a runtime in Xcode Settings > Components.')
print(max(candidates)[2])
PY
)}"

xcodebuild -project TOStackViewExample.xcodeproj -scheme TOStackViewExample \
  -destination "platform=iOS Simulator,id=$SIMULATOR_ID" \
  -parallel-testing-enabled NO \
  -derivedDataPath "${DERIVED_DATA_PATH:-build/DerivedData}" \
  CODE_SIGNING_ALLOWED=NO "$@" test
