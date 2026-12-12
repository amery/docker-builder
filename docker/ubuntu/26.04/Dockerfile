FROM ubuntu:26.04

LABEL docker-builder.version.ubuntu=26.04

# UK mirror
RUN sed -i \
	-e 's|http://archive.ubuntu.com|http://gb.archive.ubuntu.com|' \
	/etc/apt/sources.list.d/ubuntu.sources

# reduce apt-get install warnings
ENV TERM=xterm

# make sure tzdata is installed without prompts
RUN DEBIAN_FRONTEND="noninteractive" \
	apt-get update && apt-get dist-upgrade -y && apt-get install --no-install-recommends -y \
	tzdata \
	&& apt-get clean

# debconf: delaying package configuration, since apt-utils is not installed
#
RUN apt-get update && apt-get dist-upgrade -y && apt-get install --no-install-recommends -y \
	apt-utils \
	ca-certificates \
	gnupg \
	language-pack-en \
	unminimize \
	&& apt-get clean

# This system has been minimized by removing packages and content that are
# not required on a system that users do not log into.
RUN apt-get update && apt-get dist-upgrade -y \
	&& yes | unminimize \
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
	cmake \
	curl \
	flex \
	gawk \
	less \
	libtool-bin \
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

# clang, from the LLVM release named here rather than Ubuntu's default
# (21 on 26.04). The unversioned packages follow that default, so they
# are left out, and any one of them installed later brings 21 back beside
# this one: images built on this one name their LLVM packages after
# LLVM_VERSION. The commands the unversioned clang would link are linked
# to this release instead.
#
ENV LLVM_VERSION=22
LABEL docker-builder.version.llvm=$LLVM_VERSION

RUN apt-get update && apt-get install --no-install-recommends -y \
	clang-$LLVM_VERSION \
	&& apt-get clean \
	&& for x in clang clang++ clang-cl clang-cpp clang-scan-deps; do \
		ln -s "$x-$LLVM_VERSION" "/usr/bin/$x"; \
	done

# extra development and debugging tools
#
RUN apt-get update && apt-get dist-upgrade -y && apt-get install --no-install-recommends -y \
	cscope \
	gdb \
	git \
	ltrace \
	strace \
	valgrind \
	xxd \
	&& apt-get clean

# dynamic version
#
COPY builder_version.sh /usr/local/bin/builder_version

COPY 05-gnupg.sh /etc/entrypoint.d/
COPY 05-sudo.sh /etc/entrypoint.d/
COPY 10-python.sh /etc/entrypoint.d/

# trampoline
COPY shared.sh /usr/local/lib/docker-builder/entrypoint.sh
COPY entrypoint.sh /entrypoint.sh

ENTRYPOINT ["/entrypoint.sh"]
