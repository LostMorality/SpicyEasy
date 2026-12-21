import json, sys, regex
patches = json.load(open(sys.argv[1]))
src = open(sys.argv[2], encoding="utf-8").read()
v = patches["VariousJs"]
ps = dict(v["product_state"])
ps["replace"] = ps["replace"].replace("{0}", "{pairs:{" + ps["add"] + "}}")
items = [("product_state", ps), ("emptyblock", patches["free"]["emptyblock"]), ("banner_home", v["banner_home"]), ("mock", v["mock"]), ("upgradeButton", v["upgradeButton"]), ("upgradeMenu", v["upgradeMenu"])]
def conv(r):
    r = r.replace("\\", "\\\\")
    r = regex.sub(r"\$&", r"\\g<0>", r)
    r = regex.sub(r"\$(\d)", r"\\g<\1>", r)
    return r
for name, p in items:
    pat = regex.compile(p["match"], regex.IGNORECASE)
    n = len(pat.findall(src))
    src = pat.sub(conv(p["replace"]), src)
    print(f"{name} matches={n}")
open(sys.argv[3], "w", encoding="utf-8").write(src)
