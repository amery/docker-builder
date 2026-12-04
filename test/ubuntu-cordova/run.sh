#!/bin/sh
#
# Tests for docker-ubuntu-cordova-builder.
#
# run.sh [image]
#
# Without an image it takes the local build's ID, from
# .image-docker-ubuntu-cordova-builder-26.04.local. Scratch space goes to
# .tmp/test/ubuntu-cordova/, on local disk. The app build takes the
# platform, its Gradle wrapper and their dependencies from the network.
# The SDK beneath comes from ubuntu-android and has its own tests.

set -eu

T_DIR="$(readlink -f "$(dirname "$0")/..")"
T_BASE="${T_DIR%/test}"
# shellcheck source=test/lib.sh
. "$T_DIR/lib.sh"

T_IMAGE="${1:-$(cat "$T_BASE/.image-docker-ubuntu-cordova-builder-26.04.local")}"

S="$T_BASE/.tmp/test/ubuntu-cordova"
T_WS="$S/ws"
T_OUT="$S/log"

here="$T_DIR/ubuntu-cordova"

rm -rf "$S"
mkdir -p "$T_WS" "$T_OUT"

echo "== image: $T_IMAGE"

# the settings t_run passes through start empty
unset USER_AMBIENT_CAPS
export DOCKER_EXTRA_OPTS=

#
# T1: contents
#
node="$(t_image_env "$T_IMAGE" NODE_VERSION)"
tools="$(t_image_env "$T_IMAGE" ANDROID_BUILD_TOOLS_VERSIONS)"

t_check "contents" t_run_checks contents "$S/contents" "$here/contents.sh" \
	"${node%.x}" \
	"$(t_image_env "$T_IMAGE" GRADLE_VERSION)" \
	"$(t_image_env "$T_IMAGE" OPENJDK_VERSION)"

#
# T2: an app, created, given the android platform and built
#
t_check "app" t_run_checks app "$S/app" "$here/app.sh" app "${tools%% *}"

t_done
