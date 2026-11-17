# shellcheck shell=sh
#
# Shared helpers for the image tests, sourced both by the host-side
# drivers (test/<name>/run.sh) and by the scripts they run inside the
# container, so it is POSIX sh, plus the local the repository's other
# scripts use.
#
# Each check prints one PASS:, FAIL: or SKIP: line; t_done prints the
# tally and exits non-zero when anything failed.
#
# A driver sets T_DIR (this directory), T_BASE (the repository), T_IMAGE
# (the image under test), T_WS (the workspace) and T_OUT (where the logs
# go) before running anything in the image.

T_PASS=0
T_FAIL=0
T_SKIP=0

t_pass() {
	T_PASS=$((T_PASS + 1))
	echo "PASS: $*"
}

t_fail() {
	T_FAIL=$((T_FAIL + 1))
	echo "FAIL: $*"
}

t_skip() {
	T_SKIP=$((T_SKIP + 1))
	echo "SKIP: $*"
}

# t_check <description> <command...>
# Pass when the command succeeds. Its output is kept, so a failure shows
# what the command saw.
t_check() {
	local desc="$1"
	shift

	if "$@"; then
		t_pass "$desc"
	else
		t_fail "$desc"
	fi
}

# t_check_not <description> <command...>
# Pass when the command fails.
t_check_not() {
	local desc="$1"
	shift

	if "$@"; then
		t_fail "$desc"
	else
		t_pass "$desc"
	fi
}

# t_done
# Print the tally and exit with the verdict.
t_done() {
	echo "== $T_PASS passed, $T_FAIL failed, $T_SKIP skipped"
	[ "$T_FAIL" -eq 0 ] || exit 1
	exit 0
}

#
# host side
#

# t_image_env <image> <name>
# Print the value an image's config sets for an environment variable.
# The entrypoint starts the user's shell with a clean environment, so a
# script inside the container cannot read the image's ENV; the driver
# reads it here and passes it in.
t_image_env() {
	local env=

	# not through a pipe, where a failed inspect would read as empty
	env="$(docker image inspect \
		-f '{{range .Config.Env}}{{println .}}{{end}}' "$1")" || return
	printf '%s\n' "$env" | sed -n "s|^$2=||p"
}

# t_run <case> <cachedir> <command...>
# Run a command in $T_IMAGE through docker-builder-run, from $T_WS as the
# workspace, with <cachedir> holding the cached home and the test tree
# mounted. The command follows docker-builder-run's --, so it cannot be
# read as an option. Output goes to $T_OUT/<case>.log and is shown after
# the run. DOCKER_EXTRA_OPTS and USER_AMBIENT_CAPS pass through for the
# caller to set per case; the other docker-builder-run settings are
# cleared, as an inherited one could skip the run, swap the image or
# keep the command root.
t_run() {
	local name="$1" cachedir="$2" log= rc=0
	shift 2

	log="$T_OUT/$name.log"
	mkdir -p "$T_OUT" "$cachedir"
	# docker takes a relative source for a volume name
	cachedir="$(readlink -f "$cachedir")"

	(
		# set -e does not hold left of the ||
		cd "$T_WS" || exit
		unset DOCKER_BUILDER_RUN_LIB DOCKER_DIR DOCKER_BUILD_FORCE \
			DOCKER_BUILD_OPT DOCKER_EXPOSE DOCKER_RUN_ENV USER_IS_SUDO
		DOCKER_ID="$T_IMAGE" \
		DOCKER_RUN_WS="$T_WS" \
		DOCKER_RUN_CACHEDIR="$cachedir" \
		DOCKER_RUN_VOLUMES="!$T_DIR" \
			exec "$T_BASE/bin/docker-builder-run" -- "$@"
	) < /dev/null > "$log" 2>&1 || rc=$?

	echo "== $name"
	cat "$log"
	[ "$rc" -eq 0 ] || echo "== $name: exit $rc"
	return "$rc"
}

# t_run_checks <case> <cachedir> <script> [<argument>...]
# t_run for a script built on this library. It passes only when the
# script's own tally is in the log, with a check passed and none failed,
# so neither a run that never reached the script nor one that checked
# nothing can pass.
t_run_checks() {
	t_run "$@" &&
		grep -q '^== [1-9][0-9]* passed, 0 failed' "$T_OUT/$1.log"
}
