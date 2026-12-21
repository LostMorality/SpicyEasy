import os, re, shutil, sys, zipfile

appdata = os.environ["APPDATA"]
spotify = os.path.join(appdata, "Spotify")
apps = os.path.join(spotify, "Apps")
cfg = os.path.join(appdata, "spicetify")
ini = os.path.join(cfg, "config-xpui.ini")
backup = os.path.join(cfg, "Backup")
raw = os.path.join(cfg, "Extracted", "Raw")
log = os.path.join(cfg, "calls.log")
os.makedirs(cfg, exist_ok=True)
args = [a for a in sys.argv[1:] if a not in ("-n", "--bypass-admin", "-q")]
if args[:1] == ["-v"]:
    vf = os.path.join(os.environ["LOCALAPPDATA"], "spicetify", "fake-version.txt")
    print(open(vf).read().strip() if os.path.exists(vf) else "2.38.0")
    sys.exit(0)
with open(log, "a") as f:
    f.write(" ".join(sys.argv[1:]) + "\n")
if not os.path.exists(ini):
    open(ini, "w").write("[Setting]\nspotify_path = x\n\n[AdditionalOptions]\nextensions = \ncustom_apps = marketplace\n\n[Preprocesses]\ndisable_sentry = 0\ndisable_ui_logging = 0\n\n[Patch]\nxpui.js_find_1 = keepme\nxpui.js_repl_1 = keepme2\n")

def set_key(key, value):
    t = open(ini).read()
    if key == "extensions":
        m = re.search(r"(?m)^extensions[ \t]*=[ \t]*(.*)$", t)
        items = [x for x in m.group(1).strip().split("|") if x]
        for v in value.split("|"):
            if v.endswith("-"):
                items = [x for x in items if x != v[:-1]]
            elif v not in items:
                items.append(v)
        t = t[: m.start(1)] + "|".join(items) + t[m.end(1):]
    else:
        t = re.sub(rf"(?m)^({re.escape(key)}[ \t]*=[ \t]*).*$", lambda m: m.group(1) + value, t)
    open(ini, "w").write(t)

if not args:
    sys.exit(0)
cmd = args[0]
if cmd == "config":
    kv = args[1:]
    for i in range(0, len(kv), 2):
        set_key(kv[i], kv[i + 1])
    sys.exit(0)
for c in args:
    if c == "backup":
        spa = os.path.join(apps, "xpui.spa")
        if not os.path.exists(spa):
            print("Spotify is not backupable"); sys.exit(1)
        shutil.rmtree(backup, ignore_errors=True)
        shutil.rmtree(raw, ignore_errors=True)
        os.makedirs(backup)
        for n in os.listdir(apps):
            if n.endswith(".spa"):
                shutil.copy(os.path.join(apps, n), backup)
        zipfile.ZipFile(spa).extractall(os.path.join(raw, "xpui"))
    elif c == "apply":
        flag = os.path.join(cfg, "fail-apply-once")
        if os.path.exists(flag):
            os.remove(flag)
            print("apply failed on purpose"); sys.exit(1)
        if not os.path.isdir(backup):
            print("no backup"); sys.exit(1)
        dest = os.path.join(apps, "xpui")
        if not os.path.isdir(dest) or os.path.exists(os.path.join(apps, "xpui.spa")):
            # real spicetify apply runs os.RemoveAll(Apps) when Spotify is not applied yet
            shutil.rmtree(apps)
            os.makedirs(apps)
        shutil.rmtree(dest, ignore_errors=True)
        shutil.copytree(os.path.join(raw, "xpui"), dest)
    elif c == "restore":
        shutil.rmtree(apps)
        os.makedirs(apps)
        for n in os.listdir(backup):
            if n.endswith(".spa"):
                shutil.copy(os.path.join(backup, n), apps)
    elif c == "auto":
        pass
    else:
        print("unknown", c); sys.exit(1)
sys.exit(0)
