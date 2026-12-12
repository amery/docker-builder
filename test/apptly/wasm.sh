#!/bin/sh
#
# T1, inside the container as the workspace user: WebAssembly, built by
# Go, optimised by wasm-opt, and run under wasmtime and node.
#
# wasm.sh <wasmtime version>
#
# The expected version comes from the image's own ENV, which the driver
# reads and passes in. The fixture module is copied into the workspace,
# the current directory, and built there.

# shellcheck disable=SC2329 # the predicates run through t_check "$@"
set -eu
# shellcheck source=test/lib.sh
. "$(dirname "$0")/../lib.sh"

wasmtime_version="$1"

src="$(dirname "$0")/hello"
mod="$PWD/hello"

# what the module prints
greeting="hello from wasm"

resolves_to() {
	[ "$(command -v "$1")" = "$2" ]
}

reports() {
	local want="$1"
	shift

	"$@" | grep -qF "$want"
}

# <command...> run from the module
in_mod() {
	(cd "$mod" && "$@")
}

prints_greeting() {
	[ "$(in_mod "$@")" = "$greeting" ]
}

go_wasip1() {
	GOOS=wasip1 GOARCH=wasm go "$@"
}

go_js() {
	GOOS=js GOARCH=wasm go "$@"
}

# a Go-built module, optimised by wasm-opt, still runs
optimised_runs() {
	in_mod go_wasip1 build -o hello.wasm . &&
		in_mod wasm-opt -all -O1 hello.wasm -o hello.opt.wasm &&
		prints_greeting wasmtime hello.opt.wasm
}

rm -rf "$mod"
cp -R "$src" "$mod"

t_check "wasmtime $wasmtime_version" \
	reports "wasmtime $wasmtime_version " wasmtime --version

t_check "PATH finds go_wasip1_wasm_exec" \
	resolves_to go_wasip1_wasm_exec /usr/local/bin/go_wasip1_wasm_exec
t_check "PATH finds go_js_wasm_exec" \
	resolves_to go_js_wasm_exec /usr/local/bin/go_js_wasm_exec

t_check "go test, wasip1 under wasmtime" in_mod go_wasip1 test ./...
t_check "go run, wasip1 under wasmtime" prints_greeting go_wasip1 run .
t_check "go test, js under node" in_mod go_js test ./...

t_check "wasm-opt, run by wasmtime" optimised_runs

t_done
