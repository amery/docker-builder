#!/bin/sh
#
# T2, inside the container as the workspace user: an app build.
#
# app.sh <dir> <tools>
#
# Creates an app in <dir>, adds the android platform at the major of the
# image's global cordova-android and builds it; the build installs
# nothing into the SDK, and the APK passes apksigner and aapt2 from
# build-tools <tools>. Run from the test workspace.

# shellcheck disable=SC2329 # the predicates run through t_check "$@"
set -eu
# shellcheck source=test/lib.sh
. "$(dirname "$0")/../lib.sh"

dir="$1"
tools="$2"
sdk="${ANDROID_HOME:-}"
apk="$dir/platforms/android/app/build/outputs/apk/debug/app-debug.apk"

# the SDK's installed packages, one per line
packages() {
	find "$sdk" -mindepth 2 -maxdepth 3 -name package.xml -printf '%h\n' | sort
}

in_app() {
	(cd "$dir" && "$@")
}

# platform add fetches from npm, never the image's global copy, so the
# test asks for the major the image is matched to
global_major() {
	node -p "require('/usr/lib/node_modules/$1/package.json').version.split('.')[0]"
}

platform_android() {
	local ls

	ls="$(in_app cordova platform ls)" &&
		echo "$ls" &&
		echo "$ls" | grep -q "^ *android $major\\."
}

signed() {
	"$sdk/build-tools/$tools/apksigner" verify "$apk"
}

badged() {
	"$sdk/build-tools/$tools/aapt2" dump badging "$apk" |
		grep -q "^package: name='org.example.t2'"
}

t_check "ANDROID_HOME is set" [ -n "$sdk" ]
before="$(packages)"

if ! major="$(global_major cordova-android)"; then
	t_fail "the image has a global cordova-android"
	t_done
fi

t_check "cordova create" cordova create "$dir" org.example.t2 T2
t_check "cordova platform add android@$major" \
	in_app cordova platform add "android@$major"
t_check "the android platform is $major" platform_android
t_check "cordova build android" in_app cordova build android
t_check "the build installed nothing" [ "$(packages)" = "$before" ]
t_check "apksigner $tools verifies the APK" signed
t_check "aapt2 $tools reads the APK" badged

t_done
