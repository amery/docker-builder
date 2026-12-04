#!/bin/sh
#
# T1, inside the container as the workspace user: what the image ships.
#
# contents.sh <api versions> <build-tools versions> <jdk major>
#
# The expected versions come from the image's own ENV, which the driver
# reads and passes in.

# shellcheck disable=SC2329 # the predicates run through t_check "$@"
set -eu
# shellcheck source=test/lib.sh
. "$(dirname "$0")/../lib.sh"

api="$1"
build_tools="$2"
jdk="$3"
sdk="${ANDROID_HOME:-}"

# sorted, one per line
words() {
	printf '%s\n' "$@" | sort
}

same_list() {
	[ "$(find "$1" -mindepth 1 -maxdepth 1 -printf '%f\n' | sort)" = "$2" ]
}

java_major() {
	"${JAVA_HOME:-}/bin/java" -version 2>&1 | grep -q "version \"$1[.\"]"
}

no_mode_short() {
	[ -z "$(find "$sdk" -type "$1" ! -perm "-$2" -print -quit)" ]
}

resolves_to() {
	[ "$(command -v "$1")" = "$2" ]
}

t_check "ANDROID_HOME is /opt/android-sdk" [ "$sdk" = /opt/android-sdk ]
t_check "ANDROID_SDK_ROOT matches ANDROID_HOME" \
	[ "${ANDROID_SDK_ROOT:-}" = "$sdk" ]
# what follows is the image's own copy, not an overlay of the cached home
t_check_not "SDK is not overlaid" mountpoint -q "$sdk"
# .sdk is the Android CLI's record of what it installed
t_check "SDK top level holds only the installed packages" \
	same_list "$sdk" "$(words .sdk build-tools cmdline-tools licenses platform-tools platforms)"

platforms=
for x in $api; do
	platforms="$platforms android-$x"
done

# shellcheck disable=SC2086 # word lists from the image's ENV
t_check "platforms: $api" same_list "$sdk/platforms" "$(words $platforms)"
for x in $api; do
	t_check "platforms;android-$x has android.jar" \
		[ -s "$sdk/platforms/android-$x/android.jar" ]
done

# shellcheck disable=SC2086
t_check "build-tools: $build_tools" same_list "$sdk/build-tools" "$(words $build_tools)"
for x in $build_tools; do
	t_check "build-tools;$x has aapt2" [ -x "$sdk/build-tools/$x/aapt2" ]
done

t_check "cmdline-tools holds only latest" same_list "$sdk/cmdline-tools" latest
t_check "platform-tools has adb" [ -x "$sdk/platform-tools/adb" ]
t_check "licence accepted" [ -s "$sdk/licenses/android-sdk-license" ]

t_check "every SDK file is a+rw" no_mode_short f 0666
t_check "every SDK directory is a+rwx" no_mode_short d 0777

if sudo -n true; then
	t_check "root has no ~/.android" sudo -n test ! -e /root/.android
	t_check "root has no ~/.java" sudo -n test ! -e /root/.java
else
	t_fail "root's home: the user has no sudo"
fi

t_check "login PATH finds sdkmanager in the SDK" \
	resolves_to sdkmanager "$sdk/cmdline-tools/latest/bin/sdkmanager"
t_check "login PATH finds adb in the SDK" \
	resolves_to adb "$sdk/platform-tools/adb"
# projects bring their own wrapper
t_check_not "login PATH has no gradle" command -v gradle

t_check "JAVA_HOME is set" [ -n "${JAVA_HOME:-}" ]
t_check "JDK $jdk" java_major "$jdk"
t_check "adb runs" adb version

t_done
