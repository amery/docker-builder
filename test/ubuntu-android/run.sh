#!/bin/sh
#
# Tests for docker-ubuntu-android-builder.
#
# run.sh [image]
#
# Without an image it takes the local build's ID, from
# .image-docker-ubuntu-android-builder-26.04.local. Scratch space goes to
# .tmp/test/ubuntu-android/, on local disk. TEST_NFS_DIR=<directory on NFS>
# adds the case where the cached home sits there and cannot hold an
# overlay. The app build takes a Gradle distribution, downloaded once
# into .tmp/test/dist/, and its dependencies from the network.

# shellcheck disable=SC2329 # the predicates run through t_check "$@"
set -eu

T_DIR="$(readlink -f "$(dirname "$0")/..")"
T_BASE="${T_DIR%/test}"
# shellcheck source=test/lib.sh
. "$T_DIR/lib.sh"

T_IMAGE="${1:-$(cat "$T_BASE/.image-docker-ubuntu-android-builder-26.04.local")}"

S="$T_BASE/.tmp/test/ubuntu-android"
T_WS="$S/ws"
T_OUT="$S/log"

here="$T_DIR/ubuntu-android"
marker=.test-persist
warning='E:android-sdk: cannot overlay'

path_has() {
	case ":$1:" in
	*":$2:"*) return 0 ;;
	esac
	return 1
}

warned() {
	grep -qF "$warning" "$T_OUT/$1.log"
}

on_nfs() {
	[ "$(stat -f -c %T "$1")" = nfs ]
}

rm -rf "$S"
mkdir -p "$T_WS" "$T_OUT"

echo "== image: $T_IMAGE"

home="$(t_image_env "$T_IMAGE" ANDROID_HOME)"
path="$(t_image_env "$T_IMAGE" PATH)"

# every case below names the SDK by it
if [ -z "$home" ]; then
	t_fail "image sets ANDROID_HOME"
	t_done
fi

#
# T1: contents
#
t_check "image PATH has cmdline-tools" \
	path_has "$path" "$home/cmdline-tools/latest/bin"
t_check "image PATH has platform-tools" \
	path_has "$path" "$home/platform-tools"

# the settings t_run passes through start empty, and each case sets them
unset USER_AMBIENT_CAPS
export DOCKER_EXTRA_OPTS=

t_check "contents" t_run_checks contents "$S/contents" "$here/contents.sh" \
	"$(t_image_env "$T_IMAGE" ANDROID_API_VERSIONS)" \
	"$(t_image_env "$T_IMAGE" ANDROID_BUILD_TOOLS_VERSIONS)" \
	"$(t_image_env "$T_IMAGE" OPENJDK_VERSION)"

#
# T2: 10-android-sdk.sh
#

# without CAP_SYS_ADMIN
t_check "plain" t_run_checks plain "$S/plain" "$here/plugin.sh" plain
t_check "plain: warned it cannot overlay" warned plain

export DOCKER_EXTRA_OPTS="--cap-add SYS_ADMIN"

# with it, into a fresh cache, then again over the same one
t_check "overlay" t_run_checks overlay "$S/persist" \
	"$here/plugin.sh" overlay "$marker"
t_check_not "overlay: no warning" warned overlay
t_check "overlay: $marker landed in the cached home" \
	[ -e "$S/persist$HOME/.cache/android-sdk/upper/$marker" ]
t_check "persist" t_run_checks persist "$S/persist" \
	"$here/plugin.sh" persist "$marker"
t_check "cache removable without root" rm -rf "$S/persist"

# the capability reaches the user unless USER_AMBIENT_CAPS says otherwise
t_check "ambient auto" t_run_checks ambient-auto "$S/ambient" \
	"$here/plugin.sh" ambient on
export USER_AMBIENT_CAPS=none
t_check "ambient none" t_run_checks ambient-none "$S/ambient" \
	"$here/plugin.sh" ambient off
unset USER_AMBIENT_CAPS

# an SDK something else already mounted is left alone, even with the
# capability
export DOCKER_EXTRA_OPTS="--cap-add SYS_ADMIN --tmpfs $home"
t_check "mounted" t_run_checks mounted "$S/mounted" \
	"$here/plugin.sh" mounted
t_check_not "mounted: no warning" warned mounted

# with neither variable naming the SDK, the plugin sets nothing up, even
# with the capability
export DOCKER_EXTRA_OPTS="--cap-add SYS_ADMIN -e ANDROID_HOME= -e ANDROID_SDK_ROOT="
t_check "unnamed" t_run_checks unnamed "$S/unnamed" \
	"$here/plugin.sh" unnamed "$home"
t_check_not "unnamed: no warning" warned unnamed
export DOCKER_EXTRA_OPTS="--cap-add SYS_ADMIN"

# a cached home on NFS cannot hold the upper directory
if [ -z "${TEST_NFS_DIR:-}" ]; then
	t_skip "nfs: TEST_NFS_DIR not set"
elif ! on_nfs "$TEST_NFS_DIR"; then
	t_fail "nfs: $TEST_NFS_DIR is not on NFS"
else
	nfs="$TEST_NFS_DIR/.docker-builder-test-android"
	rm -rf "$nfs"
	t_check "nfs" t_run_checks nfs "$nfs" "$here/plugin.sh" plain
	t_check "nfs: warned it cannot overlay" warned nfs
	t_check "nfs: cache removable" rm -rf "$nfs"
fi

#
# T3: an app build
#
gradle_version=9.9.1
gradle_sha256=d8a18a7a841dd5df825d35a685fad6f2d7f12ac0c280e57b67c27b4a520ba228
zip="$T_BASE/.tmp/test/dist/gradle-$gradle_version-bin.zip"

fetch_gradle() {
	[ ! -e "$zip" ] || return 0
	mkdir -p "${zip%/*}"
	curl -fLsS -m 600 -o "$zip~" \
		"https://services.gradle.org/distributions/${zip##*/}" || return
	mv "$zip~" "$zip"
}

gradle_checks() {
	echo "$gradle_sha256  $zip" | sha256sum -c --quiet
}

# downloaded once, checked on every run
if ! fetch_gradle || ! gradle_checks; then
	t_fail "Gradle $gradle_version, fetched and checked"
	t_done
fi

# by the image's unzip, as the host may have none
ln "$zip" "$T_WS/"
if ! t_run gradle "$S/gradle" unzip -q "${zip##*/}"; then
	t_fail "Gradle $gradle_version unpacked"
	t_done
fi
rm "$T_WS/${zip##*/}"
mv "$T_WS/gradle-$gradle_version" "$T_WS/gradle"

tools="$(t_image_env "$T_IMAGE" ANDROID_BUILD_TOOLS_VERSIONS)"
tools="${tools%% *}"
# a build-tools release the image does not ship, at or above AGP's
# minimum, which a lower one falls back to
missing=36.1.0

export DOCKER_EXTRA_OPTS=
t_check "app" t_run_checks app "$S/app" "$here/app.sh" build app "$tools"

# what a build fetches lands in the overlay and stays for the next
export DOCKER_EXTRA_OPTS="--cap-add SYS_ADMIN"
t_check "fetch" t_run_checks fetch "$S/fetch" \
	"$here/app.sh" fetch app-fetch "$missing"
t_check "fetch: build-tools;$missing landed in the cached home" \
	[ -d "$S/fetch$HOME/.cache/android-sdk/upper/build-tools/$missing" ]
t_check "fetched" t_run_checks fetched "$S/fetch" \
	"$here/app.sh" fetched app-fetched "$missing"
t_check "fetched: cache removable without root" rm -rf "$S/fetch"

# without the capability, it goes with the container
export DOCKER_EXTRA_OPTS=
t_check "fetch plain" t_run_checks fetch-plain "$S/fetch-plain" \
	"$here/app.sh" fetch app-fetch-plain "$missing"
t_check "fetch plain: gone" t_run_checks fetch-gone "$S/fetch-plain" \
	"$here/app.sh" absent "$missing"

t_done
