// Windows stand-in for spicetify.exe and for running SpotX in the engine tests.
// The test adds one JSON line to the end of a copy of this program.
package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"os"
	"os/exec"
)

func main() {
	self, err := os.Executable()
	if err != nil {
		panic(err)
	}
	raw, err := os.ReadFile(self)
	if err != nil {
		panic(err)
	}
	var cfg struct{ Python, Script, Version string }
	if err := json.Unmarshal(raw[bytes.LastIndexByte(raw, '\n')+1:], &cfg); err != nil {
		panic(err)
	}
	args := os.Args[1:]
	if cfg.Version != "" && len(args) > 0 && args[0] == "-v" {
		fmt.Println(cfg.Version)
		return
	}
	for i, a := range args {
		if a == "-File" && i+2 <= len(args) {
			args = args[i+2:]
			break
		}
	}
	cmd := exec.Command(cfg.Python, append([]string{"-I", cfg.Script}, args...)...)
	cmd.Stdout, cmd.Stderr = os.Stdout, os.Stderr
	if err := cmd.Run(); err != nil {
		if e, ok := err.(*exec.ExitError); ok {
			os.Exit(e.ExitCode())
		}
		panic(err)
	}
}
