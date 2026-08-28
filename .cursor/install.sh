#!/usr/bin/env bash
#
# Cloud Agent environment bootstrap for the Adv360 Pro ZMK config.
#
# Sets up a native ZMK/Zephyr toolchain (no Docker required) that mirrors the
# steps run by the GitHub Actions build and the Docker `make` build:
#   1. System build dependencies for Zephyr
#   2. A Python venv containing `west`
#   3. The ZMK/Zephyr west workspace (west init/update/zephyr-export)
#   4. The Zephyr SDK with the arm-zephyr-eabi toolchain
#
# The script is idempotent: it can be re-run safely and skips work that is
# already complete.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
VENV_DIR="${HOME}/.zmk-venv"
# Zephyr 3.2 (used by the ReFil adv360 fork) pairs with Zephyr SDK 0.15.x.
SDK_VERSION="0.15.2"
SDK_DIR="${HOME}/zephyr-sdk-${SDK_VERSION}"

echo "==> Installing system build dependencies"
sudo apt-get update -qq
sudo apt-get install -y --no-install-recommends \
  git cmake ninja-build gperf ccache dfu-util device-tree-compiler wget \
  python3-dev python3-pip python3-venv python3-setuptools python3-wheel \
  xz-utils file make gcc gcc-multilib g++-multilib libmagic1

echo "==> Creating Python venv with west (${VENV_DIR})"
if [ ! -d "${VENV_DIR}" ]; then
  python3 -m venv "${VENV_DIR}"
fi
# shellcheck disable=SC1091
source "${VENV_DIR}/bin/activate"
pip install --quiet --upgrade pip
pip install --quiet west

echo "==> Initializing west workspace"
cd "${REPO_ROOT}"
if [ ! -d "${REPO_ROOT}/.west" ]; then
  west init -l config
fi
west update
west zephyr-export
pip install --quiet -r zephyr/scripts/requirements-base.txt

echo "==> Installing Zephyr SDK ${SDK_VERSION} (arm-zephyr-eabi)"
if [ ! -d "${SDK_DIR}" ]; then
  ARCHIVE="zephyr-sdk-${SDK_VERSION}_linux-x86_64_minimal.tar.gz"
  cd "${HOME}"
  wget -q "https://github.com/zephyrproject-rtos/sdk-ng/releases/download/v${SDK_VERSION}/${ARCHIVE}"
  tar xf "${ARCHIVE}"
  rm -f "${ARCHIVE}"
  cd "${SDK_DIR}"
  # -t installs the arm toolchain, -h registers host tools, -c registers the
  # Zephyr SDK CMake package so `west build` can locate it automatically.
  ./setup.sh -t arm-zephyr-eabi -h -c
fi

echo "==> Environment ready. Build firmware with: bin/build_local.sh"
