#!/bin/sh
#
# Tests for docker-apptly-builder's WebAssembly tooling, on 24.04 and
# 26.04 alike.
#
# run.sh [image]
#
# Without an image it takes the ID of 26.04's local build, from
# .image-docker-apptly-builder-26.04.local. Scratch space goes to
# .tmp/test/apptly/, on local disk. Nothing is fetched: the fixture module
# has no dependencies.

set -eu

T_DIR="$(readlink -f "$(dirname "$0")/..")"
T_BASE="${T_DIR%/test}"
# shellcheck source=test/lib.sh
. "$T_DIR/lib.sh"

T_IMAGE="${1:-$(cat "$T_BASE/.image-docker-apptly-builder-26.04.local")}"

S="$T_BASE/.tmp/test/apptly"
T_WS="$S/ws"
T_OUT="$S/log"

here="$T_DIR/apptly"

rm -rf "$S"
mkdir -p "$T_WS" "$T_OUT"

echo "== image: $T_IMAGE"

# the settings t_run passes through start empty
unset USER_AMBIENT_CAPS
export DOCKER_EXTRA_OPTS=

#
# T1: WebAssembly
#
t_check "wasm" t_run_checks wasm "$S/home" "$here/wasm.sh" \
	"$(t_image_env "$T_IMAGE" WASMTIME_VERSION)"

t_done
