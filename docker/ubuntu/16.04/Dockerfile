FROM ubuntu:16.04

LABEL docker-builder.version.ubuntu=16.04

# UK mirror
RUN sed -i \
	-e 's|http://archive.ubuntu.com|http://gb.archive.ubuntu.com|' \
	/etc/apt/sources.list

# reduce apt-get install warnings
ENV TERM=xterm

# debconf: delaying package configuration, since apt-utils is not installed
#
RUN apt-get update && apt-get dist-upgrade -y && apt-get install --no-install-recommends -y \
	apt-utils \
	ca-certificates \
	gnupg \
	language-pack-en \
	&& apt-get clean

# use a locale with utf-8 support
#
ENV LANG=en_GB.UTF-8
RUN update-locale LANG=$LANG LC_MESSAGES=POSIX

# build essentials and basic interactivity
#
RUN apt-get update && apt-get dist-upgrade -y && apt-get install --no-install-recommends -y \
	autoconf \
	autoconf-archive \
	automake \
	bash-completion \
	bison \
	build-essential \
	clang \
	cmake \
	curl \
	flex \
	gawk \
	less \
	libtool \
	man-db \
	pkg-config \
	psmisc \
	python3-dev \
	python3-pip \
	python3-setuptools \
	python3-venv \
	sudo \
	time \
	vim \
	&& apt-get clean

# extra development and debugging tools
#
RUN apt-get update && apt-get dist-upgrade -y && apt-get install --no-install-recommends -y \
	cscope \
	git \
	gdb \
	ltrace \
	strace \
	valgrind \
	&& apt-get clean

# dynamic version
#
COPY builder_version.sh /usr/local/bin/builder_version

COPY 05-gnupg.sh /etc/entrypoint.d/
# shadow's su has no --pty, so an interactive login drops privileges
# with chroot and misses the PAM session that would restore the locale
COPY 05-locale.sh /etc/entrypoint.d/
COPY 05-sudo.sh /etc/entrypoint.d/
COPY 10-python.sh /etc/entrypoint.d/

# trampoline
COPY shared.sh /usr/local/lib/docker-builder/entrypoint.sh
COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
