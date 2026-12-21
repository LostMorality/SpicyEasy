import os, shutil, sys, zipfile

argv = sys.argv[1:]
path = argv[argv.index("-SpotifyPath") + 1]
with open(os.path.join(path, "spotx-args.log"), "a") as f:
    f.write(" ".join(argv) + "\n")
apps = os.path.join(path, "Apps")
spa = os.path.join(apps, "xpui.spa")
bak = os.path.join(apps, "xpui.bak")
if os.path.isdir(os.path.join(apps, "xpui")) and os.path.exists(os.path.join(apps, "xpui", "xpui.js")):
    print("Spicetify detected"); sys.exit(1)
js = zipfile.ZipFile(spa).read("xpui.js").decode()
if "patched by spotx" in js.lower():
    if not os.path.exists(bak):
        print("NoRestore"); sys.exit(0)
    os.replace(bak, spa)
    for a, b in (("Spotify.dll.bak", "Spotify.dll"), ("Spotify.bak", "Spotify.exe"), ("chrome_elf.dll.bak", "chrome_elf.dll")):
        if os.path.exists(os.path.join(path, a)):
            os.replace(os.path.join(path, a), os.path.join(path, b))
    js = zipfile.ZipFile(spa).read("xpui.js").decode()
if os.environ.get("SPX_TEST_SPOTX_FAIL"):
    shutil.copy(os.path.join(path, "Spotify.dll"), os.path.join(path, "Spotify.dll.bak"))
    open(os.path.join(path, "Spotify.dll"), "w").write("half patched")
    print("SpotX broke"); sys.exit(1)
shutil.copy(spa, bak)
for n in ("Spotify.dll", "Spotify.exe", "chrome_elf.dll"):
    shutil.copy(os.path.join(path, n), os.path.join(path, n.replace(".exe", "").replace(".dll", ".dll") + ".bak") if n != "Spotify.exe" else os.path.join(path, "Spotify.bak"))
open(os.path.join(path, "Spotify.dll"), "w").write("patched dll")
with zipfile.ZipFile(spa, "w") as z:
    z.writestr("xpui.js", "// Patched by SpotX\n" + js)
for n in os.listdir(path):
    if n.startswith("v8_context_snapshot"):
        os.rename(os.path.join(path, n), os.path.join(path, "V" + n[1:]))
print("SpotX done")
