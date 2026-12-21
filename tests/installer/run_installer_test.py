import hashlib, os, re, subprocess, sys, tempfile, shutil

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.abspath(os.path.join(here, "..", ".."))
pwsh = os.environ.get("PWSH", "pwsh")
bat_path = os.path.join(root, "installer", "Spicetify_Installer.bat")
raw = open(bat_path, "rb").read()
bat = raw.decode("ascii")
failures = []

def check(cond, label):
    print(("PASS " if cond else "FAIL ") + label)
    if not cond:
        failures.append(label)

lines = bat.split("\r\n")
check(b"\n" not in raw.replace(b"\r\n", b""), "installer: every line ends in CRLF")
check(all(len(l) < 8000 for l in lines), "installer: no line too long for cmd")
check(sum(re.fullmatch(r"set SPX_BUILD=\d+", l) is not None for l in lines) == 1, "installer: one build number line")
unpack = next(l for l in lines if "-Command \"$ErrorActionPreference='Stop'; $o=$null" in l)
cmdtext = unpack.split('-Command "', 1)[1].rsplit('"', 1)[0]

work = tempfile.mkdtemp(prefix="installer-test-")
app = os.path.join(work, "app")
os.makedirs(app)
env = dict(os.environ, SPX_SELF=bat_path, SPX_PS=app)
r = subprocess.run([pwsh, "-NoProfile", "-Command", cmdtext], env=env, capture_output=True, text=True)
check(r.returncode == 0, "unpack: runs")
expected = ["about.ps1", "credits.txt", "admininfo.ps1", "getspotify.ps1", "downgrade.ps1", "versions.ps1", "install.ps1", "addpath.ps1", "removepath.ps1", "autostart.ps1", "shortcuts.ps1", "engine.ps1", "adfree.js", "adfree-patch.ini"]
if b"\r\n#FILE:update-key.xml\r\n" in raw:
    expected.append("update-key.xml")
check(sorted(os.listdir(app)) == sorted(expected), "unpack: writes exactly the embedded files")
check(open(os.path.join(app, "engine.ps1"), "rb").read()[:3] == b"\xef\xbb\xbf", "unpack: PowerShell files get a BOM")
check(open(os.path.join(app, "adfree.js"), "rb").read()[:3] != b"\xef\xbb\xbf", "unpack: other files get no BOM")
src_engine = open(os.path.join(root, "installer", "src", "engine.ps1"), encoding="utf-8-sig").read().replace("\r\n", "\n").rstrip("\n")
check(open(os.path.join(app, "engine.ps1"), encoding="utf-8-sig").read().replace("\r\n", "\n").rstrip("\n") == src_engine, "unpack: engine matches its source")
src_adfree = open(os.path.join(root, "extension", "adfree.js")).read().replace("\r\n", "\n").rstrip("\n")
check(open(os.path.join(app, "adfree.js")).read().replace("\r\n", "\n").rstrip("\n") == src_adfree, "unpack: Adfree matches its source")
ps1 = [os.path.join(app, f) for f in os.listdir(app) if f.endswith(".ps1")]
r = subprocess.run([pwsh, "-NoProfile", "-File", os.path.join(here, "parse.ps1"), *ps1], capture_output=True, text=True)
check(r.returncode == 0, "unpack: every PowerShell script parses")
if r.returncode:
    print(r.stdout)

permission = "The above copyright notice and this permission notice shall be included"
for name in ("credits.txt", "adfree.js"):
    text = open(os.path.join(app, name)).read()
    check(all(c in text for c in ("CharlieS1103", "ririxi", "amd64fox", permission)), f"credits: {name} carries the copyright lines and the licence")
r = subprocess.run([pwsh, "-NoProfile", "-File", os.path.join(app, "about.ps1")], env=env, capture_output=True, text=True)
check(hashlib.sha256(raw).hexdigest() in r.stdout, "about: shows this file's own SHA-256")
r = subprocess.run([pwsh, "-NoProfile", "-File", os.path.join(app, "about.ps1")], env=dict(env, SPX_SELF=os.path.join(work, "gone.bat")), capture_output=True, text=True)
check(r.returncode == 0 and "could not be read" in r.stdout, "about: a file that can't be read is said plainly")

local = os.path.join(work, "Local"); roaming = os.path.join(work, "Roaming")
spotify = os.path.join(roaming, "Spotify"); os.makedirs(os.path.join(spotify, "Apps", "xpui"))
open(os.path.join(spotify, "Spotify.exe"), "w").write("x")
os.makedirs(os.path.join(local, "spicetify"))
spx = os.path.join(local, "spicetify", "spicetify.exe")
if os.name == "nt":  # Windows needs a real program here; Node also answers -v with its version
    node = shutil.which("node"); shutil.copyfile(node, spx)
    have = subprocess.run([node, "-v"], capture_output=True, text=True).stdout.strip()
else:
    open(spx, "w").write("#!/bin/sh\necho 2.38.0\n"); os.chmod(spx, 0o755); have = "v2.38.0"
mp = os.path.join(roaming, "spicetify", "CustomApps", "marketplace"); os.makedirs(mp)
open(os.path.join(mp, "extension.js"), "w").write('a version:"1.0.11" b')
open(os.path.join(roaming, "spicetify", "config-xpui.ini"), "w").write("[Setting]\ncurrent_theme = marketplace\n")
os.makedirs(os.path.join(local, "SpicetifyInstaller"))
open(os.path.join(local, "SpicetifyInstaller", "state.json"), "w").write('{"mode":"standard"}')
venv = dict(os.environ, LOCALAPPDATA=local, APPDATA=roaming, V_LATEST_SPX="999.0.0", V_LATEST_MP="1.0.12", SPX_KEY="210..123.12/17/2026 05:41 PM.on")
r = subprocess.run([pwsh, "-NoProfile", "-File", os.path.join(app, "versions.ps1")], env=venv, capture_output=True, text=True)
out = r.stdout.strip().splitlines()
check(r.returncode == 0 and all(re.fullmatch(r'set "V_[A-Z_]+=[^"%]*"', l) for l in out), "versions: every line is a safe set command")
vals = dict(l[5:-1].split("=", 1) for l in out)
check(out[-1].startswith('set "V_KEY='), "versions: the cache key is written last")
check(vals.get("V_KEY") == "210..123.12/17/2026 05:41 PM.on", "versions: cache key kept exactly")
check(vals.get("V_SPX") == have and vals.get("V_SPX_NEW") == "999.0.0", "versions: Spicetify version and newer release")
check(vals.get("V_MP") == "v1.0.11" and vals.get("V_MP_NEW") == "1.0.12", "versions: Marketplace version from its new file format")
check(vals.get("V_ADMODE") == "standard" and vals.get("V_STATE") == "on", "versions: mode and on state")
check(vals.get("V_THEME") == "Picked in Marketplace", "versions: theme")
check("WScript.Shell" not in open(os.path.join(app, "versions.ps1")).read() and "api.github.com" not in open(os.path.join(app, "versions.ps1")).read(), "versions: no shortcut scan and no GitHub call")

head = bat.split("#PS:")[0]
check(head.count("call :ps versions") == 1 and "call :ps storecheck" not in head, "menu: status script runs only through the cache")
check(re.search(r"^:back\r\ndel \"%SPX_CACHE%\\status\.cmd\"", head, re.M) is not None, "menu: cache cleared after every action")
check('start "" /b "%PSEXE%" -NoProfile -NonInteractive' in head and "-WindowStyle" not in head.split(":start")[1].split("\r\n:menu")[0], "start: update check runs in the background without hiding this window")
shutil.rmtree(work, ignore_errors=True)
for keys, block in re.findall(r"call :ask (\w+)\r\n(.*?)(?=\r\n:|\r\ncall :ask)", head, re.S):
    check(len(keys) <= 9 and len(set(keys)) == len(keys), f"menu: keys {keys} are at most nine and all different")
print(f"\n{len(failures)} failed")
sys.exit(1 if failures else 0)
