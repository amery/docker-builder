#!/bin/sh
#
# T3, inside the container as the workspace user: an app build.
#
# app.sh build <dir> <tools>     assembleDebug installs nothing into the
#                                SDK, and the APK passes apksigner and
#                                aapt2 from build-tools <tools>
# app.sh fetch <dir> <tools>     build-tools <tools> is missing, and a
#                                build asking for it installs it
# app.sh fetched <dir> <tools>   build-tools <tools> is there from the
#                                start, and a build with it installs
#                                nothing
# app.sh absent <tools>          build-tools <tools> is missing
#
# Each build takes a fresh copy of the project in <dir>. Run from the
# test workspace, which holds the Gradle distribution in gradle/ and its
# user home in gradle-home/.

# shellcheck disable=SC2329 # the predicates run through t_check "$@"
set -eu
# shellcheck source=test/lib.sh
. "$(dirname "$0")/../lib.sh"

sdk="${ANDROID_HOME:-}"
project="$(dirname "$0")/app"
apk=build/outputs/apk/debug/app-debug.apk

# the SDK's installed packages, one per line
packages() {
	find "$sdk" -mindepth 2 -maxdepth 3 -name package.xml -printf '%h\n' | sort
}

# assemble <dir> [<gradle argument>...]
assemble() {
	local dir="$1"
	shift

	cp -R "$project" "$dir" &&
		gradle/bin/gradle -g gradle-home -p "$dir" --no-daemon \
			--warning-mode all "$@" assembleDebug
}

# signed <tools> <apk>
signed() {
	"$sdk/build-tools/$1/apksigner" verify "$2"
}

# badged <tools> <apk>
badged() {
	"$sdk/build-tools/$1/aapt2" dump badging "$2" |
		grep -q "^package: name='org.example.t3'"
}

adb_serves() {
	adb start-server && adb kill-server
}

has_tools() {
	[ -x "$sdk/build-tools/$1/aapt2" ]
}

t_check "ANDROID_HOME is set" [ -n "$sdk" ]
before="$(packages)"

case "${1:-}" in
build)
	t_check "assembleDebug" assemble "$2"
	t_check "the build installed nothing" [ "$(packages)" = "$before" ]
	t_check "apksigner $3 verifies the APK" signed "$3" "$2/$apk"
	t_check "aapt2 $3 reads the APK" badged "$3" "$2/$apk"
	t_check "adb runs a server" adb_serves
	;;
fetch)
	t_check_not "build-tools;$3 is missing" has_tools "$3"
	t_check "assembleDebug with build-tools $3" assemble "$2" "-PbuildTools=$3"
	t_check "the build installed build-tools;$3" has_tools "$3"
	t_check "apksigner $3 verifies the APK" signed "$3" "$2/$apk"
	;;
fetched)
	t_check "build-tools;$3 is there" has_tools "$3"
	t_check "assembleDebug with build-tools $3" assemble "$2" "-PbuildTools=$3"
	t_check "the build installed nothing" [ "$(packages)" = "$before" ]
	;;
absent)
	t_check_not "build-tools;$2 is missing" has_tools "$2"
	;;
*)
	t_fail "unknown mode: ${1:-}"
	;;
esac

t_done
