#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
IMAGE="${IMAGE:-unihiker-kbuild:bookworm}"

if ! docker image inspect "$IMAGE" >/dev/null 2>&1; then
    docker build -t "$IMAGE" "$ROOT"
fi

"$ROOT/scripts/fetch-sources.sh"
mkdir -p "$ROOT/out"

docker run --rm \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -v "$ROOT:/work" \
    -w /work \
    -e KBUILD_BUILD_USER="${KBUILD_BUILD_USER:-unihiker}" \
    -e KBUILD_BUILD_HOST="${KBUILD_BUILD_HOST:-unihiker-kbuild}" \
    -e KBUILD_BUILD_VERSION="${KBUILD_BUILD_VERSION:-1}" \
    -e KBUILD_BUILD_TIMESTAMP="${KBUILD_BUILD_TIMESTAMP:-2026-10-30 08:23:58 UTC}" \
    -e SOURCE_DATE_EPOCH="${SOURCE_DATE_EPOCH:-1793348638}" \
    -e VERSION="${VERSION:-6.1.118-1+unihiker0.6.0}" \
    -e JOBS="${JOBS:-}" \
    "$IMAGE" bash /work/scripts/build-in-container.sh
