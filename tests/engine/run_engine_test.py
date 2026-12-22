import atexit, json, os, re, shutil, subprocess, sys, tempfile, zipfile

here = os.path.dirname(os.path.abspath(__file__))
root = os.path.abspath(os.path.join(here, "..", ".."))
pwsh = os.environ.get("PWSH", "pwsh")
ps_args = ["-NoProfile", "-ExecutionPolicy", "Bypass"] if os.name == "nt" else ["-NoProfile"]
work = os.path.realpath(tempfile.mkdtemp(prefix="engine-test-"))
local = os.path.join(work, "Local")
roaming = os.path.join(work, "Roaming")
temp = os.path.join(work, "Temp")
atexit.register(shutil.rmtree, work, ignore_errors=True)
for d in (local, roaming, temp):
    os.makedirs(d)
env = dict(os.environ, LOCALAPPDATA=local, APPDATA=roaming, TEMP=temp, TMP=temp, SPX_NO_BACKGROUND="1", SPX_NO_WINDOW="1", SPX_NO_OPEN_CHECK="1")
env.setdefault("SSL_CERT_FILE", os.path.expanduser("~/.ccr/ca-bundle.crt"))

windows = os.name == "nt"
if windows:
    shim = os.path.join(work, "shim.exe")
    subprocess.check_call(["go", "build", "-o", shim, "."], cwd=os.path.join(here, "shim"))

def make_fake(path, script, version=""):
    script = os.path.join(here, script)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    if windows:
        data = open(shim, "rb").read() + b"\n" + json.dumps({"python": sys.executable, "script": script, "version": version}).encode()
        open(path, "wb").write(data)
        return
    answer = f'if [ "$1" = "-v" ]; then echo {version}; exit 0; fi\n' if version else ""
    skip = 'while [ $# -gt 0 ] && [ "$1" != "-File" ]; do shift; done\nshift 2\n' if script.endswith("fake_spotx.py") else ""
    open(path, "w").write(f"#!/bin/sh\n{answer}{skip}exec python3 -I '{script}' \"$@\"\n")
    os.chmod(path, 0o755)

# The tests must never close or start the real Spotify, use the real PowerShell for SpotX, or share the real lock.
fake_ps = os.path.join(work, "bin", "spotx-stand-in.exe")
FAKE_SPOTX_SCRIPT = """function Get-SpotxScript {
  [IO.File]::AppendAllText((Join-Path $env:LOCALAPPDATA 'spotx-asked.log'), 'x')
  if ($env:SPX_TEST_AV) { $script:SpotxBlocked = $true; throw $AntivirusText }
  if ($env:SPX_TEST_NO_SPOTX) { throw 'SpotX could not be downloaded' }
  $dir = Join-Path $env:TEMP ('spx-spotx-' + [guid]::NewGuid().ToString('N'))
  New-Item -ItemType Directory -Path $dir | Out-Null
  $file = Join-Path $dir 'run.ps1'
  [IO.File]::WriteAllText($file, '# SpotX' + $env:SPX_TEST_OLD_SPOTX)
  if ($env:SPX_TEST_AV_LATE) { Remove-Item -LiteralPath $file }
  [pscustomobject]@{ Dir = $dir; File = $file; Mirror = $false; Commit = 'test' }
}"""

def test_engine():
    t = open(os.path.join(root, "installer", "src", "engine.ps1"), encoding="utf-8-sig").read().replace("\r\n", "\n")
    for pattern, new, count in (
        (r"(?m)^function Test-SpotifyRunning \{.*\}$", "function Test-SpotifyRunning { $env:SPX_TEST_RUNNING -eq '1' }", 1),
        (r"(?ms)^function Test-SpotifyIdle \{$.*?^\}$(?=\n\nfunction )", "function Test-SpotifyIdle { $env:SPX_TEST_IDLE -eq '1' }", 1),
        (r"(?ms)^function Stop-Spotify \{$.*?^\}$", "function Stop-Spotify { }", 1),
        (r"(?ms)^function Start-Spotify\(\[switch\]\$Minimized\) \{$.*?^\}$", "function Start-Spotify([switch]$Minimized) { if (-not $NoStart) { [IO.File]::AppendAllText((Join-Path $env:LOCALAPPDATA 'started.log'), 'x') } }", 1),
        (r"\(Join-Path \$PSHOME 'powershell\.exe'\)", "'" + fake_ps.replace("'", "''") + "'", 3),
        (r"Local\\SpicetifyInstallerEngine", "Local\\SpicetifyInstallerEngineTest", 1),
        (r"(?ms)^function Test-SmartAppControl \{$.*?^\}$", "function Test-SmartAppControl { $env:SPX_TEST_SAC -eq '1' }", 1),
        (r"(?m)^\$SpotxMain = '.*'$", "$SpotxMain = $env:SPX_TEST_SPOTX", 1),
        # SpotX itself is never downloaded here: fake_spotx.py plays its part.
        (r"(?ms)^function Get-SpotxScript \{$.*?^\}$", FAKE_SPOTX_SCRIPT, 1),
    ):
        t, n = re.subn(pattern, lambda m: new, t)
        assert n == count, f"the engine changed, so the test can't make {pattern} safe"
    return t

spx_dir = os.path.join(local, "spicetify")
make_fake(os.path.join(spx_dir, "spicetify.exe"), "fake_spicetify.py")
make_fake(fake_ps, "fake_spotx.py")

spotify = os.path.join(roaming, "Spotify")
apps = os.path.join(spotify, "Apps")
os.makedirs(apps)
open(os.path.join(spotify, "Spotify.exe"), "w").write("stock exe")
open(os.path.join(spotify, "Spotify.dll"), "w").write("stock dll")
open(os.path.join(spotify, "chrome_elf.dll"), "w").write("stock elf")
open(os.path.join(spotify, "v8_context_snapshot.bin"), "w").write("snap")
if len(sys.argv) > 1:
    stock_js = open(sys.argv[1], encoding="utf-8").read()
else:  # one line for each patch in adfree-patch.ini
    stock_js = "\n".join((
        "class A{constructor(a,b){this._product_state=a,this.productStateApi=b}}", "x={adsEnabled:!0};",
        "y={reason:z.ADS_PREMIUM,isPremium:q.payload,other:'filler filler filler',isHptoHidden:w.payload};",
        "u='/leavebehinds/v1';", 'm("(min-width: 1024px)");', 'k=()=>{f("loggedin_upgrade_menu")};'))
with zipfile.ZipFile(os.path.join(apps, "xpui.spa"), "w") as z:
    z.writestr("xpui.js", stock_js.encode())
    z.writestr("index.html", "<html></html>")

inst = os.path.join(local, "SpicetifyInstaller")
os.makedirs(inst)
open(os.path.join(inst, "engine.ps1"), "w", encoding="utf-8-sig", newline="").write(test_engine().replace("\n", "\r\n"))
shutil.copy(os.path.join(root, "extension", "adfree.js"), inst)
shutil.copy(os.path.join(root, "extension", "patches", "adfree-patch.ini"), inst)

ini = os.path.join(roaming, "spicetify", "config-xpui.ini")
failures = []

def check(cond, label):
    print(("PASS " if cond else "FAIL ") + label)
    if not cond:
        failures.append(label)

def run(*args, expect=0):
    r = subprocess.run([pwsh, *ps_args, "-File", os.path.join(inst, "engine.ps1"), *args], env=env, capture_output=True, text=True)
    out = r.stdout + r.stderr
    if r.returncode != expect:
        print(out)
    check(r.returncode == expect, f"engine {' '.join(args)} exits {expect}")
    return out

def state():
    return json.load(open(os.path.join(inst, "state.json"), encoding="utf-8-sig"))

def patch_keys():
    return [l.split("=")[0].strip() for l in open(ini).read().splitlines() if "_90" in l.split("=")[0]]

def spa_js():
    return zipfile.ZipFile(os.path.join(apps, "xpui.spa")).read("xpui.js").decode()

run("standard", "-NoStart")
check(os.path.exists(os.path.join(roaming, "spicetify", "Extensions", "adfree.js")), "standard: extension copied")
check("extensions = adfree.js" in open(ini).read(), "standard: extension listed in config")
check(len(patch_keys()) == 12 and all(k.startswith("xpui.js_") for k in patch_keys()), "standard: 6 patches written for xpui.js only")
check("xpui.js_find_1 = keepme" in open(ini).read(), "standard: user's own patches kept")
check("disable_sentry = 1" in open(ini).read() and "disable_ui_logging = 1" in open(ini).read(), "standard: sentry and UI logging off")
check(os.path.isdir(os.path.join(apps, "xpui")) and not os.path.exists(os.path.join(apps, "xpui.spa")), "standard: Spicetify applied")
check(state()["mode"] == "standard", "standard: state saved")

run("standard", "-NoStart")
check(len(patch_keys()) == 12, "standard twice: patches not duplicated")

out = run("max", "-NoStart")
check(os.path.exists(os.path.join(spotify, "spotx-args.log")), "max: SpotX ran")
args_line = open(os.path.join(spotify, "spotx-args.log")).read().splitlines()[-1]
for flag in ("-new_theme", "-no_pause", "-no_shortcut", "-sendversion_off", "-block_update_off", "-defender_exclusions_off", "-podcasts_on"):
    check(flag in args_line, f"max: SpotX got {flag}")
check(not os.path.exists(os.path.join(apps, "xpui.bak")), "max: Spicetify apply wiped Apps like the real one")
check("patched by spotx" not in zipfile.ZipFile(os.path.join(inst, "original", "xpui.spa")).read("xpui.js").decode().lower(), "max: stock xpui.spa kept outside Apps")
check("V8_context_snapshot.bin" in os.listdir(spotify), "max: snapshot renamed by SpotX")
check(patch_keys() == [], "max: Spicetify patches removed")
check(state()["mode"] == "max", "max: state saved")
check(os.path.isdir(os.path.join(apps, "xpui")), "max: Spicetify applied on top")

env["SPX_BLOCKUPD"] = "1"
env["SPX_DEFENDER"] = "1"
run("max", "-NoStart")
args_line = open(os.path.join(spotify, "spotx-args.log")).read().splitlines()[-1]
check("-block_update_on" in args_line and "-defender_exclusions_off" not in args_line, "max again: update block and Defender choice passed")
check(state()["blockUpdates"] is True, "max again: update choice saved")
del env["SPX_BLOCKUPD"]; del env["SPX_DEFENDER"]

shutil.rmtree(os.path.join(apps, "xpui"))
with zipfile.ZipFile(os.path.join(apps, "xpui.spa"), "w") as z:
    z.writestr("xpui.js", stock_js.encode())
open(os.path.join(spotify, "Spotify.dll"), "w").write("updated dll")
n_before = len(open(os.path.join(spotify, "spotx-args.log")).read().splitlines())
run("launch", "-NoStart")
n_after = len(open(os.path.join(spotify, "spotx-args.log")).read().splitlines())
check(n_after == n_before + 1, "launch after a Spotify update: SpotX re-run")
args_line = open(os.path.join(spotify, "spotx-args.log")).read().splitlines()[-1]
check("-defender_exclusions_off" in args_line, "launch: never asks about Defender")
check(os.path.isdir(os.path.join(apps, "xpui")), "launch: Spicetify re-applied")
run("launch", "-NoStart")
check(len(open(os.path.join(spotify, "spotx-args.log")).read().splitlines()) == n_after, "launch when nothing changed: no re-run")

run("standard", "-NoStart")
check(open(os.path.join(spotify, "Spotify.dll")).read() == "updated dll", "standard after max: Spotify.dll restored")
check("patched by spotx" not in zipfile.ZipFile(os.path.join(roaming, "Spotify", "Apps", "xpui.spa") if os.path.exists(os.path.join(apps, "xpui.spa")) else os.path.join(roaming, "spicetify", "Backup", "xpui.spa")).read("xpui.js").decode().lower(), "standard after max: SpotX taken out even though Apps was wiped")
check("v8_context_snapshot.bin" in os.listdir(spotify) and "V8_context_snapshot.bin" not in os.listdir(spotify), "standard after max: snapshot name restored")
check("patched by spotx" not in zipfile.ZipFile(os.path.join(roaming, "spicetify", "Backup", "xpui.spa")).read("xpui.js").decode().lower(), "standard after max: Spicetify backup is stock")
check(len(patch_keys()) == 12, "standard after max: patches back")

run("off", "-NoStart")
check(not os.path.exists(os.path.join(roaming, "spicetify", "Extensions", "adfree.js")), "off: extension removed")
check("adfree.js" not in open(ini).read(), "off: extension unlisted")
check(patch_keys() == [], "off: patches removed")
check("xpui.js_find_1 = keepme" in open(ini).read(), "off: user's own patches kept")
check(state()["mode"] == "off", "off: state saved")
check(os.path.isdir(os.path.join(apps, "xpui")), "off: Spicetify itself stays on")

st = json.loads(run("status").strip().splitlines()[-1])
check(st["mode"] == "off" and st["applied"] is True, "status: reports mode and applied")

check("check_spicetify_update = 0" in open(ini).read(), "ini: Spicetify's own GitHub check turned off")
calls_log = os.path.join(roaming, "spicetify", "calls.log")
run("standard", "-NoStart")
n_calls = len(open(calls_log).read().splitlines())
import time
t0 = time.time()
run("launch", "-NoStart")
fast = time.time() - t0
t0 = time.time()
subprocess.run([pwsh, "-NoProfile", "-Command", "exit 0"], env=env)
bare = time.time() - t0
print(f"launch fast path took {fast:.2f}s, bare PowerShell start {bare:.2f}s")
check(len(open(calls_log).read().splitlines()) == n_calls, "launch fast path: Spicetify not called at all")
check(fast - bare < 1.0, "launch fast path: under a second on top of PowerShell's own start")
with open(os.path.join(inst, "adfree.js"), "a") as f:
    f.write("\nvoid 0;\n")
run("launch", "-NoStart")
check(open(os.path.join(inst, "adfree.js")).read() == open(os.path.join(roaming, "spicetify", "Extensions", "adfree.js")).read(), "launch: newer Adfree copied in")
check(any(l.strip().endswith("apply") for l in open(calls_log).read().splitlines()[n_calls:]), "launch: newer Adfree applied")
shutil.copy(os.path.join(root, "extension", "adfree.js"), inst)
run("launch", "-NoStart")

run("autoupdate", "-Value", "off")
check(state()["autoUpdate"] is False, "autoupdate off saved")
latest = open(os.path.join(inst, "cache", "latest.cmd")).read()
check('set "V_AUTOUPD=0"' in latest, "latest.cmd: auto update shown off")
run("autoupdate", "-Value", "on")
check(state()["autoUpdate"] is True, "autoupdate on saved")

import hashlib, http.server, threading, functools
srv_dir = os.path.join(work, "srv")
os.makedirs(srv_dir)
handler = functools.partial(http.server.SimpleHTTPRequestHandler, directory=srv_dir)
class Quiet(http.server.ThreadingHTTPServer):
    pass
httpd = Quiet(("127.0.0.1", 0), lambda *a, **k: handler(*a, **k))
http.server.SimpleHTTPRequestHandler.log_message = lambda *a: None
threading.Thread(target=httpd.serve_forever, daemon=True).start()
base_url = f"http://127.0.0.1:{httpd.server_address[1]}"
env["SPX_RELEASE_API"] = base_url
market = os.path.join(roaming, "spicetify", "CustomApps", "marketplace")
os.makedirs(market)
for n, body in (("extension.js", 'console.log("Marketplace v1.0.11");version:"1.0.11"'), ("index.js", "x"), ("manifest.json", "{}"), ("style.css", "")):
    open(os.path.join(market, n), "w").write(body)

def cli_zip(ver, reported, extras=()):
    name = f"spicetify-{ver}-windows-x64.zip"
    path = os.path.join(srv_dir, name)
    with zipfile.ZipFile(path, "w") as z:
        fake = os.path.join(work, "fake-spicetify")
        make_fake(fake, "fake_spicetify.py", reported)
        info = zipfile.ZipInfo("spicetify.exe")
        info.external_attr = 0o100755 << 16
        z.writestr(info, open(fake, "rb").read())
        for extra in extras:
            z.writestr(extra, "x")
        z.writestr("Themes/README.md", "themes")
    return name, path

def market_zip(ver):
    path = os.path.join(srv_dir, "marketplace.zip")
    with zipfile.ZipFile(path, "w") as z:
        z.writestr("marketplace-dist/extension.js", f'console.log("Marketplace v{ver}");version:"{ver}"')
        z.writestr("marketplace-dist/index.js", "y")
        z.writestr("marketplace-dist/manifest.json", "{}")
        z.writestr("marketplace-dist/style.css", "")
    return "marketplace.zip", path

def release(repo, tag, files, bad_digest=False):
    assets = []
    for name, path in files:
        d = hashlib.sha256(open(path, "rb").read()).hexdigest()
        if bad_digest:
            d = "0" * 64
        assets.append({"name": name, "browser_download_url": f"{base_url}/{name}", "size": os.path.getsize(path), "digest": "sha256:" + d})
    json.dump({"tag_name": "v" + tag, "assets": assets}, open(os.path.join(srv_dir, repo.replace("/", "-") + ".json"), "w"))

release("spicetify/cli", "2.39.0", [cli_zip("2.39.0", "2.39.0")], bad_digest=True)
release("spicetify/marketplace", "1.0.12", [market_zip("1.0.12")])
run("check", "-Force")
check(not os.path.exists(os.path.join(inst, "staged", "cli")), "update check: Spicetify download with a bad SHA-256 rejected")
check(os.path.exists(os.path.join(inst, "staged", "marketplace", "version.txt")), "update check: Marketplace staged")
check(state()["latestSpicetify"] == "2.39.0" and state()["latestMarketplace"] == "1.0.12", "update check: newest versions recorded")
latest = open(os.path.join(inst, "cache", "latest.cmd")).read()
check("Marketplace v1.0.12" in latest and 'V_LATEST_SPX=2.39.0' in latest, "latest.cmd: shows what is ready")
last = state()["lastCheck"]
run("check")
check(state()["lastCheck"] == last, "update check: throttled to twice a day")

release("spicetify/cli", "2.39.0", [cli_zip("2.39.0", "2.39.0")])
run("check", "-Force")
check(os.path.exists(os.path.join(inst, "staged", "cli", "files", "spicetify.exe")), "update check: Spicetify staged after a good download")
n_calls = len(open(calls_log).read().splitlines())
run("launch", "-NoStart")
st_cli = subprocess.run([os.path.join(spx_dir, "spicetify.exe"), "-v"], env=env, capture_output=True, text=True).stdout.strip()
check(st_cli == "2.39.0", "launch: staged Spicetify installed")
check(os.path.exists(os.path.join(spx_dir, "Themes", "README.md")), "launch: Spicetify package files copied")
check("Marketplace v1.0.12" in open(os.path.join(market, "extension.js")).read(), "launch: staged Marketplace installed")
check(not os.path.exists(os.path.join(inst, "staged", "cli")) and not os.path.exists(os.path.join(inst, "staged", "marketplace")), "launch: staging cleared")
new_calls = open(calls_log).read().splitlines()[n_calls:]
check(any("backup" in l for l in new_calls) and new_calls[-1].strip().endswith("apply"), "launch: Spicetify re-backed up and applied after its update")
check(os.path.isdir(os.path.join(apps, "xpui")) and len(patch_keys()) == 12, "launch: ad blocking still on after updates")
check(os.path.exists(os.path.join(inst, "previous", "cli", "spicetify.exe")), "launch: previous Spicetify kept for rollback")

release("spicetify/cli", "2.40.0", [cli_zip("2.40.0", "0.0.1")])
run("update", expect=1)
st_cli = subprocess.run([os.path.join(spx_dir, "spicetify.exe"), "-v"], env=env, capture_output=True, text=True).stdout.strip()
check(st_cli == "2.39.0", "update: broken Spicetify rolled back")
check("cli:2.40.0" in state()["skip"], "update: broken version skipped next time")
run("check", "-Force")
check(not os.path.exists(os.path.join(inst, "staged", "cli")), "update check: skipped version not downloaded again")
out = run("update")
check("up to date" in out, "update: says when everything is up to date")

keys = os.path.join(work, "keys")
os.makedirs(keys)
subprocess.check_call(["node", os.path.join(here, "sign.mjs"), "keygen", keys])
shutil.copy(os.path.join(keys, "update-key.xml"), inst)
def make_bat(build, adfree_extra):
    eng = test_engine()
    adf = open(os.path.join(root, "extension", "adfree.js")).read().replace("\r\n", "\n") + adfree_extra
    patch = open(os.path.join(root, "extension", "patches", "adfree-patch.ini")).read().replace("\r\n", "\n")
    body = f"@echo off\nset SPX_BUILD={build}\ngoto :eof\n#PS:engine\n{eng.rstrip()}\n#END\n#FILE:adfree.js\n{adf.rstrip()}\n#END\n#FILE:adfree-patch.ini\n{patch.rstrip()}\n#END\n"
    path = os.path.join(srv_dir, f"inst-{build}.bat")
    open(path, "wb").write(body.replace("\n", "\r\n").encode())
    return path
def manifest(build, path, sig_from=None):
    sig = subprocess.check_output(["node", os.path.join(here, "sign.mjs"), "sign", os.path.join(keys, "private.pem"), sig_from or path], text=True)
    json.dump({"version": f"9.{build}", "build": build, "url": f"{base_url}/{os.path.basename(path)}", "sha256": hashlib.sha256(open(path, "rb").read()).hexdigest(), "signature": sig}, open(os.path.join(srv_dir, "update.json"), "w"))
env["SPX_UPDATE_URL"] = f"{base_url}/update.json"
env["SPX_BUILD"] = "210"
good = make_bat(300, "\nvoid 300;\n")
evil = make_bat(301, "\nvoid 301;\n")
manifest(301, evil, sig_from=good)
run("check", "-Force")
check(not os.path.exists(os.path.join(inst, "staged", "installer")), "installer update: wrong signature rejected")
manifest(300, good)
run("check", "-Force")
check(os.path.exists(os.path.join(inst, "staged", "installer", "build.txt")), "installer update: signed update staged")
run("launch", "-NoStart")
check(open(os.path.join(inst, "adfree.js")).read().rstrip().endswith("void 300;"), "installer update: new Adfree unpacked")
check(open(os.path.join(roaming, "spicetify", "Extensions", "adfree.js")).read().rstrip().endswith("void 300;"), "installer update: new Adfree applied to Spotify")
check(os.path.exists(os.path.join(inst, "installer", "Spicetify_Installer-300.bat")), "installer update: new installer saved for next start")
check(state()["installerBuild"] == 300, "installer update: build recorded")
run("check", "-Force")
check(not os.path.exists(os.path.join(inst, "staged", "installer")), "installer update: same build not downloaded again")
st = json.loads(run("status").strip().splitlines()[-1])
check(st["autoUpdate"] is True and st["staged"] == [], "status: shows auto update and nothing waiting")

def write_state(**changes):
    st = state(); st.update(changes)
    json.dump(st, open(os.path.join(inst, "state.json"), "w"))
def cli_version():
    return subprocess.run([os.path.join(spx_dir, "spicetify.exe"), "-v"], env=env, capture_output=True, text=True).stdout.strip()
def text(*parts):
    p = os.path.join(*parts)
    return open(p, encoding="utf-8").read() if os.path.isfile(p) else ""
def spotx_runs():
    return len(open(os.path.join(spotify, "spotx-args.log")).read().splitlines())
def fail_next_apply():
    open(os.path.join(roaming, "spicetify", "fail-apply-once"), "w").close()

os.makedirs(os.path.join(spx_dir, "zz-blocked", "inside"))
release("spicetify/cli", "2.41.0", [cli_zip("2.41.0", "2.41.0", ["zz-blocked"])])
run("check", "-Force")
run("launch", "-NoStart")
check(cli_version() == "2.39.0", "Spicetify copy that fails halfway: old one put back")
check("cli:2.41.0" in state()["skip"], "Spicetify copy that fails halfway: version skipped")

moved = os.path.join(inst, "installer-moved")
os.rename(os.path.join(inst, "installer"), moved)
open(os.path.join(inst, "installer"), "w").close()
manifest(302, make_bat(302, "\nvoid 302;\n"))
run("check", "-Force")
run("launch", "-NoStart")
check(text(inst, "adfree.js").rstrip().endswith("void 300;"), "installer update that fails halfway: old files put back")
check(state()["installerBuild"] == 300 and text(inst, "build.txt").strip() == "300", "installer update that fails halfway: old build number kept")
os.remove(os.path.join(inst, "installer"))
os.rename(moved, os.path.join(inst, "installer"))

manifest(303, make_bat(303, "\nvoid 303;\n"))
run("check", "-Force")
fail_next_apply()
run("launch", "-NoStart")
check(text(inst, "adfree.js").rstrip().endswith("void 300;"), "installer update that can't be applied: old files put back")
check(text(roaming, "spicetify", "Extensions", "adfree.js").rstrip().endswith("void 300;"), "installer update that can't be applied: old Adfree back in Spotify")
check(state()["installerBuild"] == 300 and "installer:303" in state()["skip"], "installer update that can't be applied: skipped, old build number kept")
check(not os.path.exists(os.path.join(inst, "installer", "Spicetify_Installer-303.bat")), "installer update that can't be applied: new installer removed")

def update_spotify(version):
    open(os.path.join(spotify, "Spotify.dll"), "w").write("updated dll")
    shutil.rmtree(os.path.join(apps, "xpui"))
    with zipfile.ZipFile(os.path.join(apps, "xpui.spa"), "w") as z:
        z.writestr("xpui.js", stock_js.encode())
    write_state(spotifyVersion=version)
def starts():
    path = os.path.join(local, "started.log")
    return os.path.getsize(path) if os.path.exists(path) else 0
run("max", "-NoStart")
for action, tag in (("launch", "1.0.13"), ("update", "1.0.14")):
    release("spicetify/marketplace", tag, [market_zip(tag)])
    run("check", "-Force")
    update_spotify("0.0.0")
    before = spotx_runs()
    opened = starts()
    run(action, "-NoStart")
    check(starts() == opened, f"max, {action} -NoStart: Spotify stays closed after the repair")
    check(f"Marketplace v{tag}" in text(market, "extension.js"), f"max, {action}: Marketplace updated")
    check(spotx_runs() == before + 1, f"max, {action}: SpotX runs again when Spotify and Marketplace both changed")
    check(state()["spotifyVersion"] != "0.0.0", f"max, {action}: new Spotify version recorded after the repair")
update_spotify("0.0.0")
opened = starts()
run("launch")
check(starts() == opened + 1, "max, launch: Spotify opens once after the repair")

env["SPX_TEST_SAC"] = "1"
before, opened = spotx_runs(), starts()
out = run("launch")
check(state()["mode"] == "standard" and "Smart App Control" in out, "Smart App Control, launch: a Max PC moves to Standard and says why")
check(open(os.path.join(spotify, "Spotify.exe")).read() == "stock exe" and spotx_runs() == before, "Smart App Control, launch: Spotify's signed files are back and SpotX didn't run")
check(starts() == opened + 1, "Smart App Control, launch: Spotify opens")
del env["SPX_TEST_SAC"]
run("max", "-NoStart")
env["SPX_TEST_SAC"] = env["SPX_TEST_RUNNING"] = "1"
run("launch", "-NoStart")
check(state()["mode"] == "standard", "Smart App Control, launch: moves to Standard even when a Spotify process is left open")
del env["SPX_TEST_RUNNING"]
before = spotx_runs()
out = run("max", "-NoStart", expect=1)
check(state()["mode"] == "standard" and spotx_runs() == before and "Nothing was changed" in out, "Smart App Control, max: refused before anything changes")
del env["SPX_TEST_SAC"]
run("max", "-NoStart")
env["SPX_TEST_SAC"] = "1"
run("check", "-Force")
run("update", "-NoStart")
check(state()["mode"] == "standard", "Smart App Control, update: a Max PC moves to Standard")
del env["SPX_TEST_SAC"]
run("standard", "-NoStart")

def spotx_release(n):
    os.makedirs(os.path.join(srv_dir, "spotx", "patches"), exist_ok=True)
    open(os.path.join(srv_dir, "spotx", "run.ps1"), "w").write("# SpotX")
    open(os.path.join(srv_dir, "spotx", "patches", "patches.json"), "w").write(json.dumps({"n": n}))
env["SPX_TEST_SPOTX"] = f"{base_url}/spotx"
spotx_release(1)
write_state(autoUpdate=True)
run("check", "-Force")
check(state()["latestSpotx"] == "", "SpotX update: not looked for on Standard")
run("max", "-NoStart")
first = state()["spotxId"]
check(len(first) == 33 and state()["latestSpotx"] == first, "SpotX update: the version that patched Spotify is remembered")
before = spotx_runs()
run("check", "-Force")
run("launch", "-NoStart")
check(spotx_runs() == before, "SpotX update: same version isn't patched in again")
spotx_release(2)
write_state(autoUpdate=False)
run("check", "-Force")
run("launch", "-NoStart")
check(spotx_runs() == before, "SpotX update: left alone when automatic updates are off")
write_state(autoUpdate=True)
run("check", "-Force")
check("SpotX" in text(inst, "cache", "latest.cmd"), "SpotX update: shown as ready to install")
env["SPX_TEST_RUNNING"] = "1"
run("launch", "-NoStart")
check(spotx_runs() == before, "SpotX update: waits while Spotify is open")
del env["SPX_TEST_RUNNING"]
opened = starts()
run("launch")
check(spotx_runs() == before + 1 and state()["spotxId"] == state()["latestSpotx"] != first, "SpotX update: patched in at the next open")
check(starts() == opened + 1, "SpotX update: Spotify opens once")
run("launch", "-NoStart")
check(spotx_runs() == before + 1, "SpotX update: only patched in once")
spotx_release(3)
run("update", "-NoStart")
check(spotx_runs() == before + 2 and state()["spotxId"] == state()["latestSpotx"], "SpotX update: Check and update now patches it in too")
spotx_release(4)
update_spotify("0.0.0")
opened = starts()
run("update")
check(spotx_runs() == before + 3 and starts() == opened + 1, "SpotX update: Check and update now also works when Spotify updated too")
env["SPX_TEST_OLD_SPOTX"] = " older"
run("max", "-NoStart")
del env["SPX_TEST_OLD_SPOTX"]
run("check", "-Force")
check(state()["latestSpotx"] != state()["spotxId"], "SpotX update: an older copy that ran isn't mistaken for the newest")
run("launch", "-NoStart")
check(state()["latestSpotx"] == state()["spotxId"], "SpotX update: the older copy is replaced")
before = spotx_runs() - 2
spotx_release(5)
env["SPX_TEST_NO_SPOTX"] = "1"
opened = starts()
run("update", expect=1)
del env["SPX_TEST_NO_SPOTX"]
check(starts() == opened + 1, "SpotX update that can't download: Check and update now still opens Spotify")
run("check", "-Force")
env["SPX_TEST_NO_SPOTX"] = "1"
run("launch", "-NoStart")
check(spotx_runs() == before + 2 and "patched by spotx" in text(apps, "xpui", "xpui.js").lower(), "SpotX update that can't download: Spotify keeps the SpotX it had")
del env["SPX_TEST_NO_SPOTX"]
run("check", "-Force")
env["SPX_TEST_SPOTX_FAIL"] = "1"
out = run("launch", "-NoStart")
del env["SPX_TEST_SPOTX_FAIL"]
check("Could not update SpotX" in out and os.path.isdir(os.path.join(apps, "xpui")) and "adfree.js" in open(ini).read(), "SpotX update that breaks: Spotify still gets Adfree")
check(len(patch_keys()) == 12, "SpotX update that breaks: Standard's patches used")
check(open(os.path.join(spotify, "Spotify.dll")).read() == "updated dll", "SpotX update that breaks: Spotify's own files are back")
now = spotx_runs()
run("launch", "-NoStart")
check(spotx_runs() == now, "SpotX update that breaks: not tried again at every open")
run("check", "-Force")
run("launch", "-NoStart")
check(state()["spotxId"] == state()["latestSpotx"] != "" and "patched by spotx" in text(apps, "xpui", "xpui.js").lower() and not patch_keys(), "SpotX update that breaks: the next check tries again and it works")
spotx_release(6)
update_spotify("0.0.0")
env["SPX_TEST_SPOTX_FAIL"] = "1"
opened = starts()
run("update", expect=1)
check(starts() == opened + 1 and len(patch_keys()) == 12 and text(spotify, "Spotify.dll") == "updated dll" and os.path.isdir(os.path.join(apps, "xpui")), "SpotX breaks after a Spotify update: files back, Adfree on, Spotify opens")
del env["SPX_TEST_SPOTX_FAIL"]
run("launch", "-NoStart")
check(state()["spotifyVersion"] != "0.0.0" and "patched by spotx" in text(apps, "xpui", "xpui.js").lower() and not patch_keys(), "SpotX breaks after a Spotify update: repaired at the next open")
spotx_release(7)
run("check", "-Force")
fail_next_apply()
run("launch", "-NoStart")
check(state()["pendingApply"] is False and os.path.isdir(os.path.join(apps, "xpui")), "SpotX update where Spicetify fails once: Spicetify is put in again")
env["SPX_TEST_SPOTX_FAIL"] = "1"
run("launch", "-Force", "-NoStart")
del env["SPX_TEST_SPOTX_FAIL"]
check(state()["spotxId"] == "" and len(patch_keys()) == 12, "same SpotX breaks when it is put in again: known to be gone")
run("check", "-Force")
run("launch", "-NoStart")
check(state()["spotxId"] == state()["latestSpotx"] != "" and not patch_keys(), "same SpotX breaks when it is put in again: back after the next check")
release("spicetify/marketplace", "1.0.15", [market_zip("1.0.15")])
run("check", "-Force")
update_spotify("0.0.0")
env["SPX_TEST_NO_SPOTX"] = "1"
run("launch", "-NoStart")
del env["SPX_TEST_NO_SPOTX"]
check("Marketplace v1.0.15" in text(market, "extension.js") and len(patch_keys()) == 12, "Spotify and Marketplace updated but SpotX can't download: Standard's patches used")
run("launch", "-NoStart")
check(state()["spotifyVersion"] != "0.0.0" and not patch_keys(), "Spotify and Marketplace updated but SpotX can't download: SpotX is back at the next open")
check(not [n for n in os.listdir(temp) if n.startswith("spx-spotx-")], "SpotX update: no temporary folders left")
run("standard", "-NoStart")

# Every opening looks for updates first.
del env["SPX_NO_OPEN_CHECK"]
run("max", "-NoStart")
release("spicetify/marketplace", "1.0.16", [market_zip("1.0.16")])
spotx_release(20)
opened, before = starts(), spotx_runs()
out = run("launch")
check("Marketplace v1.0.16" in text(market, "extension.js") and spotx_runs() == before + 1 and state()["spotxId"] == state()["latestSpotx"], "opening: new Marketplace and SpotX are found and put in before Spotify opens")
check("Found an update" in out and starts() == opened + 1, "opening: says why it takes longer, and Spotify opens once")
write_state(lastCheck="")
out = run("launch")
check("Found an update" not in out and spotx_runs() == before + 1 and starts() == opened + 2, "opening: nothing new, Spotify opens straight away")
check(state()["lastCheck"] != "", "opening: the time of the check is saved")
spotx_release(21)
env["SPX_TEST_RUNNING"] = "1"
run("launch")
check(spotx_runs() == before + 1 and starts() == opened + 3, "opening while Spotify is in use: it is left alone")
env["SPX_TEST_IDLE"] = "1"
run("launch")
check(spotx_runs() == before + 2 and starts() == opened + 4, "opening while Spotify only sits in the tray: updated first")
del env["SPX_TEST_RUNNING"]; del env["SPX_TEST_IDLE"]
spotx_release(22)
write_state(autoUpdate=False)
run("launch", "-NoStart")
check(spotx_runs() == before + 2, "opening with automatic updates off: no check")
write_state(autoUpdate=True)
run("launch", "-Autostart", "-NoStart")
check(spotx_runs() == before + 2, "starting with Windows: no waiting for a check")
env["SPX_TEST_SPOTX_FAIL"] = "1"
run("launch", "-NoStart")
check(state()["heldUpdates"].startswith("spotx:") and len(patch_keys()) == 12, "opening with a broken SpotX: Adfree stays on and the update is set aside")
del env["SPX_TEST_SPOTX_FAIL"]
before = spotx_runs()
run("launch", "-NoStart")
check(spotx_runs() == before, "opening with a broken SpotX: not tried again straight away")
run("check", "-Force")
run("launch", "-NoStart")
check(state()["latestSpotx"] != "" and spotx_runs() == before, "opening with a broken SpotX: a background check doesn't bring it back early")
write_state(heldUpdates=re.sub(r"@\d+", "@1000", state()["heldUpdates"]))
run("launch", "-NoStart")
check(spotx_runs() == before + 1 and state()["heldUpdates"] == "" and not patch_keys(), "opening with a broken SpotX: tried again after a few hours")
release("spicetify/marketplace", "1.0.17", [market_zip("1.0.17")], bad_digest=True)
run("launch", "-NoStart")
check(state()["heldUpdates"].startswith("marketplace:1.0.17@") and "Marketplace v1.0.16" in text(market, "extension.js"), "opening with a bad download: old version kept, update set aside")
held = state()["heldUpdates"]
api = env["SPX_RELEASE_API"]
env["SPX_RELEASE_API"] = "http://127.0.0.1:9"
run("launch", "-NoStart")
env["SPX_RELEASE_API"] = api
check(state()["heldUpdates"] == held, "opening offline after a bad download: still set aside")
before = spotx_runs()
spotx_release(23)
out = run("launch", "-NoStart")
check(spotx_runs() == before + 1 and "Downloading Marketplace" not in out and state()["heldUpdates"] == held, "opening after a bad download: another update goes in without trying the bad one again")
release("spicetify/marketplace", "1.0.18", [market_zip("1.0.18")])
run("launch", "-NoStart")
check("Marketplace v1.0.18" in text(market, "extension.js"), "opening after that: a newer version still goes in at once")
newer = make_bat(400, "\nvoid 400;\n")
manifest(400, newer)
run("launch", "-NoStart")
check(state()["installerBuild"] == 400 and text(roaming, "spicetify", "Extensions", "adfree.js").rstrip().endswith("void 400;"), "opening: a new Adfree and installer go in at once")
release("spicetify/marketplace", "1.0.19", [market_zip("1.0.19")])
upd = env["SPX_UPDATE_URL"]
env["SPX_UPDATE_URL"] = "http://127.0.0.1:9/update.json"
write_state(lastCheck="")
out = run("launch", "-NoStart")
check("Marketplace v1.0.19" in text(market, "extension.js") and "check failed" not in out and state()["lastCheck"] == "", "opening when one site doesn't answer: the update goes in without asking that site again")
env["SPX_UPDATE_URL"] = upd
api, spotx_url, upd = env["SPX_RELEASE_API"], env["SPX_TEST_SPOTX"], env["SPX_UPDATE_URL"]
env["SPX_RELEASE_API"] = env["SPX_TEST_SPOTX"] = "http://127.0.0.1:9"
env["SPX_UPDATE_URL"] = "http://127.0.0.1:9/update.json"
write_state(lastCheck="")
opened = starts()
run("launch")
check(starts() == opened + 1 and state()["lastCheck"] == "", "opening offline: Spotify still opens")
env["SPX_RELEASE_API"], env["SPX_TEST_SPOTX"], env["SPX_UPDATE_URL"] = api, spotx_url, upd
env["SPX_NO_OPEN_CHECK"] = "1"
run("standard", "-NoStart")

# An antivirus that blocks SpotX: said once, then left alone until the user asks.
def spotx_asked():
    return len(text(local, "spotx-asked.log"))
del env["SPX_NO_OPEN_CHECK"]
write_state(autoUpdate=True, heldUpdates="")
env["SPX_TEST_AV"] = "1"
out = run("max", "-NoStart", expect=1)
check(state()["mode"] == "standard" and "antivirus blocked SpotX" in out and "Spotify was not changed" in out, "antivirus, picking Max: Standard stays and the reason is clear")
del env["SPX_TEST_AV"]
run("max", "-NoStart")
check(state()["mode"] == "max" and state()["spotxBlocked"] is False, "antivirus, picking Max again once it's allowed: works")
env["SPX_TEST_AV"] = "1"
spotx_release(30)
before, asked, opened = spotx_runs(), spotx_asked(), starts()
out = run("launch")
check("antivirus blocked SpotX" in out and state()["spotxBlocked"] is True and spotx_asked() == asked + 1 and starts() == opened + 1, "antivirus, new SpotX: says so and Spotify opens")
check(spotx_runs() == before and "patched by spotx" in text(apps, "xpui", "xpui.js").lower() and not patch_keys(), "antivirus, new SpotX: the SpotX that is already in stays")
check('set "V_SPOTXAV=1"' in text(inst, "cache", "latest.cmd") and 'set "V_STAGED="' in text(inst, "cache", "latest.cmd"), "antivirus: the Updates page says so")
spotx_release(31)
run("check", "-Force")
out = run("launch")
check(spotx_asked() == asked + 1 and "SpotX" not in out and starts() == opened + 2, "antivirus, another new SpotX: not tried again, so no more warnings")
release("spicetify/marketplace", "1.0.30", [market_zip("1.0.30")])
run("launch", "-NoStart")
check("Marketplace v1.0.30" in text(market, "extension.js") and spotx_asked() == asked + 1, "antivirus: everything else still updates")
update_spotify("0.0.0")
run("launch", "-NoStart")
check(spotx_asked() == asked + 1 and len(patch_keys()) == 12 and state()["spotifyVersion"] != "0.0.0", "antivirus, new Spotify: Standard's blocking takes over without asking for SpotX")
out = run("launch", "-NoStart")
check("Getting Spotify ready" not in out, "antivirus, new Spotify: only repaired once")
run("update", "-NoStart", expect=1)
check(spotx_asked() == asked + 2 and state()["spotxBlocked"] is True, "antivirus: Check and update now does try again")
del env["SPX_TEST_AV"]
run("update", "-NoStart")
check(state()["spotxBlocked"] is False and spotx_runs() == before + 1 and "patched by spotx" in text(apps, "xpui", "xpui.js").lower() and not patch_keys(), "antivirus allows it again: Check and update now puts SpotX back")
check('set "V_SPOTXAV="' in text(inst, "cache", "latest.cmd"), "antivirus allows it again: the Updates page is clean")
env["SPX_TEST_AV_LATE"] = env["SPX_TEST_SPOTX_FAIL"] = "1"
out = run("max", "-NoStart", expect=1)
check("antivirus blocked SpotX" in out and state()["spotxBlocked"] is True, "antivirus takes SpotX away just before it runs: named and remembered")
del env["SPX_TEST_AV_LATE"]; del env["SPX_TEST_SPOTX_FAIL"]
asked = spotx_asked()
run("launch", "-NoStart")
check(spotx_asked() == asked and len(patch_keys()) == 12 and os.path.isdir(os.path.join(apps, "xpui")), "antivirus takes SpotX away just before it runs: the next opening uses Standard's blocking")
run("max", "-NoStart")
check(state()["spotxBlocked"] is False and not patch_keys(), "antivirus takes SpotX away just before it runs: picking Max later works")

# The real download code, with a stand-in for the download itself.
engine_src = open(os.path.join(root, "installer", "src", "engine.ps1"), encoding="utf-8-sig").read().replace("\r\n", "\n")
parts = [re.search(p, engine_src).group(0) for p in (r"(?m)^\$AntivirusText = .*$", r"(?ms)^\$SpotxSources = @\($.*?^\)$", *(r"(?ms)^function " + n + r"\b.*?^\}$" for n in ("Test-FileBlocked", "Test-BlockError", "Get-SpotxScript")))]
probe = os.path.join(work, "download-test.ps1")
open(probe, "w", encoding="utf-8").write("param($Case)\n$ErrorActionPreference = 'Stop'\n$script:SpotxBlocked = $false\n$script:Tries = 0\nfunction Say($t, $c) { }\nfunction Invoke-RestMethod { throw 'offline' }\n" + "\n".join(parts) + """
function Invoke-WebRequest([switch]$UseBasicParsing, $TimeoutSec, $UserAgent, $Uri, $OutFile) {
  $script:Tries++
  if ($Case -eq 'offline') { throw (New-Object Net.WebException 'no connection') }
  if ($Case -eq 'virus') { throw (New-Object IO.IOException 'blocked', -2147024671) }
  if ($Case -eq 'removed') { return }
  [IO.File]::WriteAllText($OutFile, '# SpotX' + ('x' * 100001))
  if ($Case -eq 'denied' -and $env:OS -ne 'Windows_NT') { throw (New-Object UnauthorizedAccessException 'denied') }
  if ($Case -eq 'denied') {
    $acl = Get-Acl -LiteralPath $OutFile
    $me = [Security.Principal.WindowsIdentity]::GetCurrent().User
    $acl.AddAccessRule((New-Object Security.AccessControl.FileSystemAccessRule $me, 'ReadData', 'Deny'))
    Set-Acl -LiteralPath $OutFile -AclObject $acl
  }
}
$msg = 'ok'
try { $s = Get-SpotxScript; Remove-Item -LiteralPath $s.Dir -Recurse -Force } catch { $msg = $_.Exception.Message }
"$Case|$script:Tries|$script:SpotxBlocked|$msg"
""")
old_left, new_left = (os.path.join(temp, "spx-spotx-" + n) for n in ("old", "new"))
for left in (old_left, new_left):
    os.makedirs(left)
os.utime(old_left, (time.time() - 7200,) * 2)
for case, tries, blocked, says in (("fine", 1, False, "ok"), ("offline", 2, False, "GitHub or its mirror"), ("denied", 1, True, "antivirus"), ("removed", 1, True, "antivirus"), ("virus", 1, True, "antivirus")):
    r = subprocess.run([pwsh, *ps_args, "-File", probe, "-Case", case], env=env, capture_output=True, text=True)
    out = r.stdout.strip()
    ok = out.startswith(f"{case}|{tries}|{blocked}|") and says in out
    if not ok:
        print(out, r.stderr)
    check(ok, f"SpotX download, {case}: " + ("antivirus named, mirror left alone" if blocked else "handled"))
check(not os.path.exists(old_left) and os.path.isdir(new_left), "SpotX download: an old leftover folder is cleared, a recent one is left alone")
os.rmdir(new_left)
check(not [n for n in os.listdir(temp) if n.startswith("spx-spotx-")], "SpotX download: no temporary folders left")
env["SPX_NO_OPEN_CHECK"] = "1"
run("standard", "-NoStart")

for args, field, want in ((["autoupdate", "-Value", "off"], "autoUpdate", False), (["prepare"], "autoUpdate", False)):
    hold = subprocess.Popen([pwsh, *ps_args, "-Command", "$m = New-Object Threading.Mutex($false, 'Local\\SpicetifyInstallerEngineTest'); [void]$m.WaitOne(); 'held'; [void][Console]::In.ReadLine(); $m.ReleaseMutex()"], env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, text=True)
    hold.stdout.readline()
    eng = subprocess.Popen([pwsh, *ps_args, "-File", os.path.join(inst, "engine.ps1"), *args], env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(4)
    waiting = eng.poll() is None
    write_state(latestSpicetify="7.7.7")
    hold.stdin.write("\n"); hold.stdin.close(); hold.wait(); eng.wait(60)
    check(waiting and state()["latestSpicetify"] == "7.7.7" and state()[field] is want, f"{args[0]}: keeps what another run saved while it waited")

# Spotify's launch options come from Spicetify's settings file. An empty line there must not pull in the next one.
engine_src = open(os.path.join(root, "installer", "src", "engine.ps1"), encoding="utf-8-sig").read().replace("\r\n", "\n")
probe = os.path.join(work, "flags-test.ps1")
open(probe, "w", encoding="utf-8").write("param($SpxIni)\n$ErrorActionPreference = 'Stop'\n" + re.search(r"(?ms)^function Get-LaunchFlags \{$.*?^\}$", engine_src).group(0) + "\n'[' + (@(Get-LaunchFlags) -join '][') + ']'\n")
flags_ini = os.path.join(work, "flags.ini")
for label, body, want in (
    ("empty", "spotify_launch_flags   = \ncheck_spicetify_update = 0\n", "[]"),
    ("empty, Windows line ends", "spotify_launch_flags   = \r\ncheck_spicetify_update = 0\r\n", "[]"),
    ("empty, then a blank line", "spotify_launch_flags =\n\n[Preprocesses]\n", "[]"),
    ("empty, end of the file", "spotify_launch_flags =", "[]"),
    ("not there", "check_spicetify_update = 0\n", "[]"),
    ("one", "spotify_launch_flags = --minimized \r\ncheck_spicetify_update = 0\r\n", "[--minimized]"),
    ("two", "spotify_launch_flags = --a=1 | --b\ncheck_spicetify_update = 0\n", "[--a=1][--b]"),
):
    open(flags_ini, "w", encoding="utf-8", newline="").write("[Setting]\n" + body)
    r = subprocess.run([pwsh, *ps_args, "-File", probe, "-SpxIni", flags_ini], env=env, capture_output=True, text=True)
    if r.stdout.strip() != want:
        print(repr(r.stdout), r.stderr)
    check(r.stdout.strip() == want, f"launch options, {label}: {want}")

# The Ad-free shortcuts carry the app ID that Spotify's window gets, so both share one taskbar icon.
if os.name == "nt":
    folder = os.path.join(work, "links")
    for d in (os.path.join("Programs", "Music"), "Desktop"):
        os.makedirs(os.path.join(folder, d))
    start, desk, other = (os.path.join(folder, *n) for n in (("Programs", "Music", "Spotify (Ad-free).lnk"), ("Desktop", "Spotify (Ad-free).lnk"), ("Desktop", "Spotify.lnk")))
    engine_src = open(os.path.join(root, "installer", "src", "engine.ps1"), encoding="utf-8-sig").read().replace("\r\n", "\n")
    parts = [re.search(p, engine_src).group(0) for p in (r"(?m)^\$AppId = .*$", r"(?ms)^function Add-AppIdType \{$.*?^'@\n\}$", r"(?ms)^function Set-ShortcutId \{$.*?^\}$")]
    parts[2], n = re.subn(r"\[Environment\]::GetFolderPath\(('\w+')\)", r"Join-Path $Folder \1", parts[2])
    assert n == 2, "the engine changed, so the test can't use its own folders"
    probe = os.path.join(work, "links-test.ps1")
    open(probe, "w", encoding="utf-8").write("param($Folder)\n$ErrorActionPreference = 'Stop'\nfunction Write-Log($t) { \"LOG $t\" }\n" + "\n".join(parts) + """
Set-ShortcutId
$s = New-Object -ComObject Shell.Application
foreach ($p in 'Programs\\Music', 'Desktop') { foreach ($i in $s.NameSpace((Join-Path $Folder $p)).Items()) { "$p|$($i.Name)|$($i.ExtendedProperty('System.AppUserModel.ID'))|$($i.GetLink.Arguments)" } }
"none|$([SpicetifyInstaller.AppId]::SetWindows([int[]]@(-1), $AppId))"
""")
    links_test = lambda: subprocess.run([pwsh, *ps_args, "-File", probe, "-Folder", folder], env=env, capture_output=True, text=True)
    make = "$s = New-Object -ComObject WScript.Shell; foreach ($p in $env:LINKS.Split('|')) { $l = $s.CreateShortcut($p); $l.TargetPath = \"$env:SystemRoot\\System32\\cmd.exe\"; $l.Arguments = 'engine launch'; $l.Save() }"
    subprocess.run([pwsh, *ps_args, "-Command", make], env={**env, "LINKS": "|".join((start, desk, other))}, check=True)
    before = open(other, "rb").read()
    r = links_test()
    out = r.stdout
    print(out, r.stderr)
    check(out.count("|SpicyEasy.Spotify|engine launch") == 2 and "LOG" not in out, "taskbar: both Ad-free shortcuts get the shared ID and still open the same thing")
    check(open(other, "rb").read() == before, "taskbar: Spotify's own shortcut is left alone")
    check("none|False" in out, "taskbar: no Spotify window, nothing marked")
    os.remove(start)
    stamp = os.stat(desk).st_mtime_ns
    r = links_test()
    if r.returncode:
        print(r.stdout, r.stderr)
    check(r.returncode == 0 and "Desktop|Spotify (Ad-free)|SpicyEasy.Spotify|" in r.stdout and "LOG" not in r.stdout and os.stat(desk).st_mtime_ns == stamp and not os.path.exists(start), "taskbar: done once, and a deleted shortcut stays deleted")

httpd.shutdown()
for k in ("SPX_RELEASE_API", "SPX_UPDATE_URL", "SPX_BUILD"):
    del env[k]

print(f"\n{len(failures)} failed")
sys.exit(1 if failures else 0)
