#!/bin/bash
set -euo pipefail

cd "${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "$0")/.." && pwd)}"

if ! command -v xcodegen >/dev/null 2>&1; then
  brew install xcodegen
fi

if ! command -v rustup >/dev/null 2>&1; then
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --default-toolchain 1.95.0 --profile minimal
  export PATH="$HOME/.cargo/bin:$PATH"
fi

rustup toolchain install 1.95.0 --profile minimal
rustup target add --toolchain 1.95.0 aarch64-apple-ios
rustup default 1.95.0

EXTRA_ARGS=()
if [[ -n "${CI_BUILD_NUMBER:-}" ]]; then
  EXTRA_ARGS+=(--build-number "$CI_BUILD_NUMBER")
fi
if [[ -n "${APPLE_TEAM_ID:-}" ]]; then
  EXTRA_ARGS+=(--team-id "$APPLE_TEAM_ID")
fi

python3 scripts/patch-fork.py "${EXTRA_ARGS[@]}"
FLIGHT_FETCH_LOCKED=1 bash Tools/prepare.sh
