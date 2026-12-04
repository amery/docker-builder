FROM quay.io/amery/docker-ubuntu-builder:26.04

# build: !arm64

ENV OPENJDK_VERSION="21"
ENV ANDROID_API_VERSIONS="36 37.0"
ENV ANDROID_BUILD_TOOLS_VERSIONS="36.0.0"
ENV ANDROID_CMD_VERSION="16111833_latest"
# Google lists only a sha1 for this archive (repository2-3.xml); this is
# the sha256 of the download that matched it.
ENV ANDROID_CMD_SHA256="0877a1d048fe4a24efe2eff536ca4223f7adeb58648bb81909d33c446918cfa8"

#
# update world
#
RUN apt-get update \
	&& DEBIAN_FRONTEND="noninteractive" apt-get dist-upgrade -y \
	&& apt-get clean

#
# Java
#
ENV JAVA_HOME="/usr/lib/jvm/java-${OPENJDK_VERSION}-openjdk-amd64"

RUN apt-get update && apt-get install -y \
		openjdk-${OPENJDK_VERSION}-jdk-headless \
		unzip \
	&& apt-get clean

#
# Android SDK
#
ENV ANDROID_HOME="/opt/android-sdk"
ENV ANDROID_SDK_ROOT="$ANDROID_HOME"
ENV PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"

# Open to every user: AGP and sdkmanager install into the SDK as the
# workspace user, whose UID is only known at run time. 10-android-sdk.sh
# overlays the workspace's cache on it, when it can, to keep what they add.
# sdkmanager runs through the Android CLI, which it downloads into root's
# ~/.android; no other user's home sees it, so it goes.
RUN curl -fLsS -o /tmp/commandlinetools-linux.zip \
		https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMD_VERSION}.zip \
	&& echo "$ANDROID_CMD_SHA256  /tmp/commandlinetools-linux.zip" | sha256sum -c \
	&& unzip /tmp/commandlinetools-linux.zip -d "$ANDROID_HOME" \
	&& export SDKMANAGER="$ANDROID_HOME/cmdline-tools/bin/sdkmanager --sdk_root=$ANDROID_HOME" \
	&& $SDKMANAGER --update \
	&& $SDKMANAGER --install \
		"cmdline-tools;latest" \
		"platform-tools" \
	&& for x in $ANDROID_API_VERSIONS; do \
			echo "platforms;android-$x"; \
		done | xargs -r $SDKMANAGER --install \
	&& for x in $ANDROID_BUILD_TOOLS_VERSIONS; do \
			echo "build-tools;$x"; \
		done | xargs -r $SDKMANAGER --install \
	&& cd "$ANDROID_HOME/cmdline-tools" \
	&& rm -f /tmp/commandlinetools-linux.zip \
	&& ls -1d latest/* | cut -d/ -f2- | xargs -rt rm -rf \
	&& chmod -R a+rwX "$ANDROID_HOME" \
	&& rm -rf /root/.android /root/.java

COPY 10-android-sdk.sh /etc/entrypoint.d/
