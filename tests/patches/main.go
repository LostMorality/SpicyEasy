package main

import (
	"fmt"
	"os"
	"regexp"
	"strings"

	"github.com/go-ini/ini"
)

func main() {
	tmpl, _ := os.ReadFile(os.Args[1])
	target := os.Args[2]
	src, _ := os.ReadFile(os.Args[3])
	out := os.Args[4]
	cfgText := "[Patch]\n" + strings.ReplaceAll(string(tmpl), "@_", target+"_")
	opts := ini.LoadOptions{IgnoreContinuation: true, IgnoreInlineComment: true}
	cfg, err := ini.LoadSources(opts, []byte(cfgText))
	if err != nil {
		panic(err)
	}
	tmp := out + ".ini"
	if err := cfg.SaveTo(tmp); err != nil {
		panic(err)
	}
	cfg, err = ini.LoadSources(opts, tmp)
	if err != nil {
		panic(err)
	}
	sec := cfg.Section("Patch")
	reFind := regexp.MustCompile(`^([\w\d\-~\.]+)_find_(\d+)$`)
	content := string(src)
	for _, key := range sec.Keys() {
		m := reFind.FindStringSubmatch(key.Name())
		if m == nil {
			continue
		}
		repl, errAll := sec.GetKey(m[1] + "_repl_all_" + m[2])
		if errAll != nil {
			repl = sec.Key(m[1] + "_repl_" + m[2])
		}
		re, err := regexp.Compile(key.String())
		if err != nil {
			fmt.Printf("%s COMPILE ERROR %v\n", key.Name(), err)
			continue
		}
		n := len(re.FindAllStringIndex(content, -1))
		if errAll == nil {
			content = re.ReplaceAllString(content, repl.String())
		} else if loc := re.FindStringSubmatchIndex(content); loc != nil {
			content = content[:loc[0]] + string(re.ExpandString(nil, repl.String(), content, loc)) + content[loc[1]:]
		}
		fmt.Printf("%s matches=%d find=%q repl=%q\n", key.Name(), n, key.String(), repl.String())
	}
	os.WriteFile(out, []byte(content), 0644)
}
