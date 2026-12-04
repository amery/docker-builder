FROM quay.io/amery/docker-ubuntu-android-builder:26.04

# build: !arm64

ENV NODE_VERSION="24.x"
ENV GRADLE_VERSION="8.14.8"
ENV GRADLE_SHA256="94da89692fc3ca6d2d0ce6bb48548762ea0f1897ba444286f5c7f3759c7af651"

LABEL docker-builder.version.nodejs="$NODE_VERSION"

LABEL docker-builder.run-env.npm="NPM_CONFIG_PREFIX"

#
# update world
#
RUN apt-get update \
	&& DEBIAN_FRONTEND="noninteractive" apt-get dist-upgrade -y \
	&& apt-get clean

#
# node.js
#
RUN curl -fsSL https://deb.nodesource.com/gpgkey/nodesource-repo.gpg.key | gpg --dearmor -o /etc/apt/keyrings/nodesource.gpg \
	&& echo "deb [signed-by=/etc/apt/keyrings/nodesource.gpg] https://deb.nodesource.com/node_${NODE_VERSION} nodistro main" \
		> /etc/apt/sources.list.d/nodesource.list \
	&& apt-get update && apt-get install -y \
		nodejs \
	&& apt-get clean

# update npm and install corepack, yarn and pnpm
#
RUN npm i -g \
		npm@latest \
		corepack@latest \
		yarn@latest \
		pnpm@latest \
	&& rm -rf ~/.npm

COPY 10-node.sh /etc/entrypoint.d/
COPY 20-node-pnpm.sh /etc/entrypoint.d/

#
# gradle
#
# cordova-android regenerates the project's wrapper at every build with
# the gradle on PATH, so it needs one; this series is the one its
# wrapper asks for. /opt/gradle/bin reaches the login PATH through the
# entrypoint's /opt/*/bin.
RUN curl -fLsS -o /tmp/gradle.zip \
		https://services.gradle.org/distributions/gradle-${GRADLE_VERSION}-bin.zip \
	&& echo "$GRADLE_SHA256  /tmp/gradle.zip" | sha256sum -c \
	&& unzip -q /tmp/gradle.zip -d /opt \
	&& mv /opt/gradle-${GRADLE_VERSION} /opt/gradle \
	&& rm -f /tmp/gradle.zip

ENV PATH="/opt/gradle/bin:$PATH"

#
# cordova
#
# Majors only: each rebuild takes the newest release within them. A
# project's `platform add` fetches its own platform from npm; the global
# ones are what this image's Gradle and SDK are matched to and tested
# with.
RUN npm i -g \
		cordova@13 \
		cordova-android@15 \
		cordova-browser@7 \
	&& rm -rf ~/.npm

COPY builder_version.sh /usr/local/bin/builder_version
