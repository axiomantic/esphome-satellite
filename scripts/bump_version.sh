#!/usr/bin/env bash
set -euo pipefail

if [ $# -ne 1 ]; then
    echo "Usage: $0 <new_version>" >&2
    echo "Example: $0 0.4.1" >&2
    exit 1
fi

NEW_VERSION="$1"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$ROOT_DIR"

OLD_VERSION=$(grep -E '^\s*version\s*=' esphome_satellite.nimble | head -n 1 | sed -E 's/.*"([^"]+)".*/\1/')
echo "Bumping version from v$OLD_VERSION to v$NEW_VERSION across all project descriptors..."

python3 - "$NEW_VERSION" << 'PY'
import json
import re
import sys
from pathlib import Path

new_version = sys.argv[1]

# 1. Update esphome_satellite.nimble
nimble_path = Path("esphome_satellite.nimble")
nimble_text = nimble_path.read_text(encoding="utf-8")
nimble_updated, n = re.subn(
    r'^(\s*version\s*=\s*)"[^"]+"',
    rf'\1"{new_version}"',
    nimble_text,
    count=1,
    flags=re.MULTILINE,
)
if n != 1:
    raise SystemExit("Failed to update version in esphome_satellite.nimble")
nimble_path.write_text(nimble_updated, encoding="utf-8")

# 2. Update packages/respeaker_xvf3800.yaml substitutions
yaml_path = Path("packages/respeaker_xvf3800.yaml")
yaml_text = yaml_path.read_text(encoding="utf-8")
yaml_updated, n = re.subn(
    r'^(\s*version:\s*)"[^"]+"',
    rf'\1"{new_version}"',
    yaml_text,
    count=1,
    flags=re.MULTILINE,
)
if n != 1:
    raise SystemExit("Failed to update version in packages/respeaker_xvf3800.yaml")
yaml_path.write_text(yaml_updated, encoding="utf-8")

# 3. Update web/version.json if present
version_json_path = Path("web/version.json")
if version_json_path.exists():
    data = json.loads(version_json_path.read_text(encoding="utf-8"))
    data["version"] = new_version
    version_json_path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")

# 4. Update custom_components/esphome_satellite/manifest.json if present
ha_manifest_path = Path("custom_components/esphome_satellite/manifest.json")
if ha_manifest_path.exists():
    manifest_data = json.loads(ha_manifest_path.read_text(encoding="utf-8"))
    manifest_data["version"] = new_version
    ha_manifest_path.write_text(json.dumps(manifest_data, indent=2) + "\n", encoding="utf-8")
PY

NIM_OPTS=()
if [ -d "../nim-esphome/src" ]; then
    NIM_OPTS+=(--path:../nim-esphome/src)
fi
if [ -d "../nim-typestates/src" ]; then
    NIM_OPTS+=(--path:../nim-typestates/src)
fi

# 5. Regenerate web/index.html and web/manifest.json
nim r "${NIM_OPTS[@]}" scripts/generate_web.nim
rm -f scripts/generate_web

# 6. Run version sync validation test
nim r "${NIM_OPTS[@]}" tests/test_version_sync.nim
rm -f tests/test_version_sync

echo "=== Version successfully bumped and verified to v$NEW_VERSION! ==="
