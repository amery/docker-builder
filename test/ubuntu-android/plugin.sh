#!/bin/sh
#
# T2, inside the container as the workspace user: what 10-android-sdk.sh
# left behind at start.
#
# plugin.sh plain            no overlay; the SDK is writable all the same
# plugin.sh overlay <file>   overlay of the cached home, which the user
#                            owns; writes <file> into the SDK
# plugin.sh persist <file>   overlay again, and <file> is still there
# plugin.sh mounted          the SDK was already a mount point, so the
#                            plugin left it alone
# plugin.sh ambient on|off   overlay, and CAP_SYS_ADMIN in the user's
#                            ambient set or not
# plugin.sh unnamed <sdk>    neither variable named the SDK at <sdk>, so
#                            the plugin set nothing up

# shellcheck disable=SC2329 # the predicates run through t_check "$@"
set -eu
# shellcheck source=test/lib.sh
. "$(dirname "$0")/../lib.sh"

sdk="${ANDROID_HOME:-}"
cache="$HOME/.cache/android-sdk"

writable() {
	touch "$sdk/.test-writable" && rm "$sdk/.test-writable"
}

overlaid() {
	mountpoint -q "$sdk" &&
		findmnt -no OPTIONS "$sdk" | grep -qF "upperdir=$cache/upper,"
}

mounted_elsewhere() {
	mountpoint -q "$sdk" &&
		[ "$(findmnt -no FSTYPE "$sdk")" != overlay ]
}

owned() {
	[ "$(stat -c %u:%g "$1")" = "$(id -u):$(id -g)" ]
}

# has_cap <hex mask> <bit>
has_cap() {
	[ -n "$1" ] && [ $((0x$1 & (1 << $2))) -ne 0 ]
}

if [ "${1:-}" != unnamed ]; then
	t_check "ANDROID_HOME is set" [ -n "$sdk" ]
	t_check "ANDROID_SDK_ROOT matches ANDROID_HOME" \
		[ "${ANDROID_SDK_ROOT:-}" = "$sdk" ]
	t_check "SDK is writable" writable
fi

case "${1:-}" in
unnamed)
	t_check "ANDROID_HOME is not set" [ -z "$sdk" ]
	t_check "ANDROID_SDK_ROOT is not set" [ -z "${ANDROID_SDK_ROOT:-}" ]
	t_check_not "$2 is not overlaid" mountpoint -q "$2"
	t_check "no cache was made" [ ! -e "$cache" ]
	;;
plain)
	t_check_not "SDK is not overlaid" mountpoint -q "$sdk"
	;;
overlay)
	t_check "SDK is overlaid from $cache" overlaid
	for x in "$HOME/.cache" "$cache" "$cache/upper" "$cache/work"; do
		t_check "user owns ${x#"$HOME"/}" owned "$x"
	done
	t_check "write $2 into the SDK" touch "$sdk/$2"
	;;
persist)
	t_check "SDK is overlaid from $cache" overlaid
	t_check "$2 survived the container" [ -e "$sdk/$2" ]
	;;
mounted)
	t_check "SDK stays on its own mount" mounted_elsewhere
	t_check "no cache was made" [ ! -e "$cache" ]
	;;
ambient)
	amb="$(sed -n 's/^CapAmb:[[:space:]]*//p' /proc/self/status)"
	t_check "SDK is overlaid from $cache" overlaid
	t_check "CapAmb is reported" [ -n "$amb" ]
	# CAP_SYS_ADMIN is capability 21
	case "$2" in
	on)  t_check "CAP_SYS_ADMIN is ambient" has_cap "$amb" 21 ;;
	off) t_check_not "CAP_SYS_ADMIN is not ambient" has_cap "$amb" 21 ;;
	*)   t_fail "unknown ambient expectation: $2" ;;
	esac
	;;
*)
	t_fail "unknown mode: ${1:-}"
	;;
esac

t_done
