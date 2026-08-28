#!/usr/bin/env bash
#
# Build the Adv360 Pro firmware locally without Docker, using the native
# west/Zephyr toolchain set up by .cursor/install.sh.
#
# By default both halves are built. Set BUILD_RIGHT=false to build only the
# left half. Resulting .uf2 files are written to firmware/ with the same
# timestamp-commit naming used by the Docker build and CI.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENV_DIR="${HOME}/.zmk-venv"
BUILD_RIGHT="${BUILD_RIGHT:-true}"

# shellcheck disable=SC1091
source "${VENV_DIR}/bin/activate"
cd "${REPO_ROOT}"

TIMESTAMP="$(date -u +"%Y%m%d%H%M")"
COMMIT="$(git rev-parse --short HEAD)"

# Regenerate the version macro (restored afterwards so the tree stays clean).
bin/get_version.sh >/dev/null

west build -s zmk/app -d build/left -b adv360_left -- -DZMK_CONFIG="${REPO_ROOT}/config"
cp build/left/zephyr/zmk.uf2 "firmware/${TIMESTAMP}-${COMMIT}-left.uf2"

if [ "${BUILD_RIGHT}" = true ]; then
  west build -s zmk/app -d build/right -b adv360_right -- -DZMK_CONFIG="${REPO_ROOT}/config"
  cp build/right/zephyr/zmk.uf2 "firmware/${TIMESTAMP}-${COMMIT}-right.uf2"
fi

git checkout config/version.dtsi

echo "==> Firmware written to firmware/:"
ls -1 firmware/*.uf2
