#!/bin/sh

set -eu

# shellcheck disable=SC1091
. /etc/os-release

read -r STUDIO_VERSION < /opt/android-studio/.version

STUDIO_V3=$(echo "$STUDIO_VERSION" | cut -d. -f1-3)
STUDIO_V2=$(echo "$STUDIO_VERSION" | cut -d. -f1-2)

echo "$STUDIO_VERSION-ubuntu$VERSION_ID"
echo "$STUDIO_V3-ubuntu$VERSION_ID"
echo "$STUDIO_V2-ubuntu$VERSION_ID"

# latest OS
echo "$STUDIO_VERSION"
echo "$STUDIO_V3"
echo "$STUDIO_V2"
