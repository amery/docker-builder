#!/bin/sh
#
# T1, inside the container as the workspace user: what the image ships.
#
# contents.sh <node major> <gradle version> <jdk major>
#
# The expected versions come from the image's own ENV, which the driver
# reads and passes in.

# shellcheck disable=SC2329 # the predicates run through t_check "$@"
set -eu
# shellcheck source=test/lib.sh
. "$(dirname "$0")/../lib.sh"

node_major="$1"
gradle="$2"
jdk="$3"

# where npm installed the image's global packages, as the user's own
# NPM_CONFIG_PREFIX points elsewhere
global=/usr/lib/node_modules

major() {
	case "$2" in
	"$1" | "$1".*) return 0 ;;
	esac
	echo "$2 is not $1.x"
	return 1
}

# global_major <package> <major>
global_major() {
	major "$2" "$(node -p "require('$global/$1/package.json').version")"
}

resolves_to() {
	[ "$(command -v "$1")" = "$2" ]
}

gradle_is() {
	gradle --version | grep -q "^Gradle $1\$"
}

java_major() {
	"${JAVA_HOME:-}/bin/java" -version 2>&1 | grep -q "version \"$1[.\"]"
}

# builder_version's tags lead with the installed cordova
tags_lead_with() {
	local first

	first="$(builder_version | head -n 1)" &&
		echo "$first" &&
		case "$first" in
		"$1-node"*) return 0 ;;
		esac
	return 1
}

t_check "node $node_major" major "$node_major" "$(node --version | sed -e 's/^v//')"
t_check "npm runs" npm --version
t_check "pnpm runs" pnpm --version
t_check "yarn runs" yarn --version
t_check "global cordova is 13" global_major cordova 13
t_check "global cordova-android is 15" global_major cordova-android 15
t_check "global cordova-browser is 7" global_major cordova-browser 7
t_check "cordova runs" cordova --version

t_check "login PATH finds gradle in /opt/gradle" \
	resolves_to gradle /opt/gradle/bin/gradle
t_check "Gradle $gradle" gradle_is "$gradle"

t_check "JAVA_HOME is set" [ -n "${JAVA_HOME:-}" ]
t_check "JDK $jdk" java_major "$jdk"
t_check "ANDROID_HOME is set" [ -n "${ANDROID_HOME:-}" ]

t_check "builder_version names the installed cordova" \
	tags_lead_with "$(cordova --version)"

t_done
