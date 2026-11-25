#!/bin/sh

set -eu

# Directories are listed relative to the tree, as docker_dirs gives
# them; the real path of the tree tells which of them go through a
# symlink.
BASE="$(pwd -P)"

find_base() {
	local x="$1"

	while true; do
		if [ -s "$x/Dockerfile" -o -s "$x/Dockerfile.in" ]; then
			echo "$x"
		elif [ "${x%/*}" != "$x" ]; then
			x="${x%/*}"
			continue
		fi
		break
	done
}

tags() {
	local x= v=
	local d0= d1=

	for x; do
		d0="$(find_base "$x")"
		if [ ! -d "$d0" ]; then
			echo "$x: Invalid docker dir" >&2
		else
			v="${d0##*/}"
			d1="$(readlink -f "$d0")"
			n="${d1%/*}"
			n="docker-${n##*/}-builder"

			if [ "$BASE/$d0" != "$d1" ]; then
				v0="${d1##*/}"
				d0="$n:$v0"
			fi

			echo "$n:$v $d0"
		fi
	done
}

# each directory holding a Dockerfile or a Dockerfile.in, relative to
# the tree; find starts from ./* so a name beginning with a dash cannot
# pass for an option
docker_dirs() {
	find -L ./* -name 'Dockerfile' -o -name 'Dockerfile.in' |
		sed -e 's|^\./||' -e 's|/[^/]\+$||' | sort -uV
}

# process docker dirs
#
docker_dirs | while read -r x; do
	tags "$x"
done
