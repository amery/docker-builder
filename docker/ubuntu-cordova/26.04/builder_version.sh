#!/bin/sh

set -eu

# shellcheck disable=SC1091
. /etc/os-release

# what is installed, not what the registry offers
APP_VERSION="$(cordova --version)"
APP_V2=$(echo "$APP_VERSION" | cut -d. -f1-2)

NODE_VERSION="$(node --version | sed -e 's/^v//')"
NODE_V2=$(echo "$NODE_VERSION" | cut -d. -f1-2)

echo "$APP_VERSION-node$NODE_VERSION-ubuntu$VERSION_ID"
echo "$APP_VERSION-node$NODE_V2-ubuntu$VERSION_ID"
echo "$APP_V2-node$NODE_V2-ubuntu$VERSION_ID"

# latest OS
echo "$APP_VERSION-node$NODE_VERSION"
echo "$APP_VERSION-node$NODE_V2"
echo "$APP_V2-node$NODE_V2"
