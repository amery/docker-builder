FROM quay.io/amery/docker-ubuntu-vsc-nodejs-golang-builder:26.04

# xtradeb PPA provides real .deb chromium (Ubuntu's is a snap)
RUN apt-get update && apt-get dist-upgrade -y \
	&& apt-get install -y --no-install-recommends \
		software-properties-common \
	&& add-apt-repository -y ppa:xtradeb/apps \
	&& apt-get purge -y \
		software-properties-common \
	&& apt-get clean

# Chromium and headless browser support for MCP browser automation.
#
# Supports two MCP servers:
#
#   @playwright/mcp (Microsoft)
#     - headless with system chromium:
#         npx @playwright/mcp --executable-path /usr/bin/chromium --headless
#       or: PLAYWRIGHT_MCP_EXECUTABLE_PATH=/usr/bin/chromium
#     - headless with bundled chromium (needs `npx playwright install chromium`):
#         npx @playwright/mcp --headless
#     - attached to host browser via CDP:
#         npx @playwright/mcp --cdp-endpoint ws://host:9222
#       (no local browser needed, only Node.js)
#
#   chrome-devtools-mcp (Google Chrome DevTools team)
#     - debugging/performance focused, uses Puppeteer
#     - launch own browser or connect via --browserUrl / --wsEndpoint
#         npx chrome-devtools-mcp
#
RUN apt-get update && apt-get upgrade -y && apt-get install --no-install-recommends -y \
	chromium \
	xvfb \
	fonts-ipafont-gothic \
	fonts-noto-color-emoji \
	fonts-tlwg-loma-otf \
	fonts-unifont \
	fonts-wqy-zenhei \
	xfonts-cyrillic \
	xfonts-scalable \
	&& apt-get clean

# tools
#
RUN apt-get update && apt-get upgrade -y && apt-get install --no-install-recommends -y \
	protobuf-compiler \
	protoc-gen-go \
	socat \
	&& apt-get clean

# WebAssembly
#
# wasmtime runs WASI modules: what `go test` and `go run` build for
# wasip1. 48 is an LTS release, supported for 24 months where others get
# two. The sha256 of each download is the digest GitHub publishes for the
# release asset.
#
ENV WASMTIME_VERSION="48.0.11"
ENV WASMTIME_SHA256_AMD64="662d75719d9619feb70f4b365592c195dc9f62adf9707d4c7f10b0feac938192"
ENV WASMTIME_SHA256_ARM64="b849d6f371f4affed3e2ad81183dfa0ce15db71e6fdf5f1c0c65f46cd0854ec7"

RUN case "$(dpkg --print-architecture)" in \
		amd64) arch=x86_64 sha256="$WASMTIME_SHA256_AMD64" ;; \
		arm64) arch=aarch64 sha256="$WASMTIME_SHA256_ARM64" ;; \
		*) echo "wasmtime: unsupported architecture" >&2; exit 1 ;; \
	esac \
	&& name="wasmtime-v${WASMTIME_VERSION}-${arch}-linux" \
	&& curl -fLsS -o "/tmp/$name.tar.xz" \
		"https://github.com/bytecodealliance/wasmtime/releases/download/v${WASMTIME_VERSION}/$name.tar.xz" \
	&& echo "$sha256  /tmp/$name.tar.xz" | sha256sum -c \
	&& tar -C /tmp -xJf "/tmp/$name.tar.xz" \
	&& install -m 0755 "/tmp/$name/wasmtime" /usr/local/bin/wasmtime \
	&& rm -rf "/tmp/$name.tar.xz" "/tmp/$name"

# go test and go run hand a cross-built binary to go_$GOOS_$GOARCH_exec,
# looked up on PATH alone. Go ships both wasm wrappers in $GOROOT/lib/wasm
# without putting them there: wasip1 runs under wasmtime, js under node.
# Linked rather than added to PATH, which the login shell resets.
RUN goroot="$(go env GOROOT)" \
	&& ln -s "$goroot/lib/wasm/go_wasip1_wasm_exec" \
		"$goroot/lib/wasm/go_js_wasm_exec" /usr/local/bin/

# binaryen: wasm-opt, the WebAssembly optimiser, and its other tools.
#
RUN apt-get update && apt-get install --no-install-recommends -y \
	binaryen \
	&& apt-get clean

# LLVM and clang development: the LLVM and libclang headers and libraries,
# and lld, of the base's LLVM_VERSION, matching its clang.
#
RUN apt-get update \
	&& apt-get install --no-install-recommends -y \
		libclang-$LLVM_VERSION-dev \
		lld-$LLVM_VERSION \
		llvm-$LLVM_VERSION-dev \
	&& apt-get clean

# compiler-rt's builtins, which TinyGo compiles from source for each target
# and a source checkout lacks; its releases carry a copy, and no Ubuntu
# package has the sources. Laid out as llvm-project is, so a checkout's
# llvm-project linked here puts them where TinyGo looks first. The tag is
# the release of the LLVM packages above, read from their version.
#
RUN src="/usr/src/llvm-project-$LLVM_VERSION" \
	&& tag="llvmorg-$(dpkg-query -W -f '${source:Upstream-Version}' \
		"llvm-$LLVM_VERSION-dev")" \
	&& git init -q "$src" \
	&& git -C "$src" remote add origin https://github.com/llvm/llvm-project.git \
	&& git -C "$src" sparse-checkout set compiler-rt/lib/builtins \
	&& git -C "$src" fetch -q --depth 1 --filter=blob:none origin \
		"refs/tags/$tag" \
	&& git -C "$src" checkout -q FETCH_HEAD \
	&& rm -rf "$src/.git"
