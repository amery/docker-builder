FROM quay.io/amery/docker-ubuntu-android-builder:26.04

# build: !arm64

LABEL docker-builder.run-env.x11="DISPLAY"

#
# update world
#
RUN apt-get update \
	&& DEBIAN_FRONTEND="noninteractive" apt-get dist-upgrade -y \
	&& apt-get clean

#
# X11
#
RUN apt-get update && apt-get install --no-install-recommends -y \
	libgl1 \
	xauth \
	&& apt-get clean

COPY 05-display.sh /etc/entrypoint.d/05-display.sh

#
# the libraries Studio and the emulator load
#
RUN apt-get update && apt-get install --no-install-recommends -y \
	fonts-dejavu-core \
	libasound2t64 \
	libbsd0 \
	libcups2t64 \
	libdbus-1-3 \
	libdrm2 \
	libexpat1 \
	libfontconfig1 \
	libfreetype6 \
	libgbm1 \
	libgtk-3-0t64 \
	libice6 \
	libnspr4 \
	libnss3 \
	libpng16-16t64 \
	libpulse0 \
	libsm6 \
	libuuid1 \
	libx11-6 \
	libxcb1 \
	libxcomposite1 \
	libxext6 \
	libxi6 \
	libxinerama1 \
	libxkbfile1 \
	libxrandr2 \
	libxrender1 \
	libxtst6 \
	zlib1g \
	&& apt-get clean

#
# Android emulator, into the SDK and open to every user as the rest of it
#
RUN sdkmanager --sdk_root="$ANDROID_HOME" --install "emulator" \
	&& chmod -R a+rwX "$ANDROID_HOME" \
	&& rm -rf /root/.android /root/.java

#
# Android Studio
#
ENV ANDROID_STUDIO_VERSION="2026.2.1.8"
# Since 2025.3.1, the tarball is named after the release's codename.
ENV ANDROID_STUDIO_FILE="android-studio-rabbit1"
ENV ANDROID_STUDIO_SHA256="f8775c67cf899d9133712a2d7ee3ef7231e07fb16dbe0544c47e5f5babd5931b"

RUN curl -fLsS -o /tmp/android-studio-linux.tar.gz \
		"https://redirector.gvt1.com/edgedl/android/studio/ide-zips/${ANDROID_STUDIO_VERSION}/${ANDROID_STUDIO_FILE}-linux.tar.gz" \
	&& echo "$ANDROID_STUDIO_SHA256  /tmp/android-studio-linux.tar.gz" | sha256sum -c \
	&& tar -C /opt -zxf /tmp/android-studio-linux.tar.gz \
	&& rm -f /tmp/android-studio-linux.tar.gz \
	&& echo "$ANDROID_STUDIO_VERSION" > /opt/android-studio/.version

COPY builder_version.sh /usr/local/bin/builder_version
