# shellcheck shell=sh

# ANDROID_HOME is the current name, ANDROID_SDK_ROOT the deprecated one;
# images built before ANDROID_HOME was set carry only the latter. An
# image with neither has no SDK to set up.
sdk="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-}}"

if [ -n "$sdk" ]; then
	# Keep what the workspace user adds to the SDK (packages AGP or
	# sdkmanager install) by overlaying a directory of the cached home on
	# the image's copy. A pure root side-effect, as the entrypoint
	# generates the profile before dropping to the user. Best effort: the
	# mount needs CAP_SYS_ADMIN (--cap-add SYS_ADMIN, from a run-hook or
	# DOCKER_EXTRA_OPTS), and the upper directory cannot sit on overlayfs
	# or NFS. Without it the SDK stays writable, but what is added lasts
	# only as long as the container.
	#
	# USER_HOME is empty in the devcontainer flow, which bypasses the
	# entrypoint and generates the profile at image build: nothing runs
	# as root at container start to mount the overlay, so additions last
	# as long as the container there too.
	if [ -n "${USER_HOME:-}" ] && ! mountpoint -q "$sdk"; then
		upper="$USER_HOME/.cache/android-sdk"

		# The user owns the work directory too, so they can remove the
		# cache without root; overlayfs keeps only its own work/work
		# there. mount's complaint goes into the warning, as it tells a
		# missing capability from an upper it cannot use; only its first
		# line, as the rest is a generic pointer to dmesg. The warning
		# names the upper as the user knows it, in the cached home, since
		# its path in the container is not where it sits on the host.
		why=
		if ! {
			mkdir -p "$upper/upper" "$upper/work" &&
			chown "$USER_UID:$USER_GID" "$USER_HOME/.cache" "$upper" \
				"$upper/upper" "$upper/work" &&
			why="$(mount -t overlay overlay \
				-o "lowerdir=$sdk,upperdir=$upper/upper,workdir=$upper/work" \
				"$sdk" 2>&1)"
		}; then
			why="$(printf '%s\n' "$why" | head -n 1)"
			err "android-sdk: cannot overlay ~/.cache/android-sdk of the cached home on $sdk${why:+ ($why)}; additions will not persist"
		fi
	fi

	cat <<EOT

export JAVA_HOME="$JAVA_HOME"
export ANDROID_HOME="$sdk"
export ANDROID_SDK_ROOT="$sdk"
path_prepend "\${ANDROID_HOME}/emulator" \\
	"\${ANDROID_HOME}/cmdline-tools/latest/bin" \\
	"\${ANDROID_HOME}/platform-tools"
EOT
fi
unset sdk upper why
