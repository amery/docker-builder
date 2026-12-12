// Command hello is the WebAssembly fixture of the apptly image tests: it
// prints one line, so a run shows the module reached its runtime.
package main

import "fmt"

func greeting() string {
	return "hello from wasm"
}

func main() {
	fmt.Println(greeting())
}
