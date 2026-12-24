"""Makes versions of the game that run without Godot.

    python3 tools/build.py ../build            all of them
    python3 tools/build.py ../build web linux  only some: windows, linux, mac, web

The browser version comes twice: the whole game in web, and only the dog's fight in web_good_boy.

Needs Godot's export templates (Editor > Manage Export Templates), and ffmpeg for the browser version.
"""
import json
import os
import shutil
import subprocess
import sys
import zipfile

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
OUT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else os.path.join(ROOT, "..", "build"))
WANT = sys.argv[2:] or ["windows", "linux", "mac", "web"]
PART = 30_000_000
WEB_MUSIC = "0"  # Vorbis quality. 0 is about 64 kbit a second.
PAGES = {
    "web": {
        "TITLE": "Last Migration", "WHERE": "50% 55%", "cover": "cover.png", "args": [], "HEAD": "", "TIPS": "",
        "ABOUT": "A playable pixel art adventure game that runs in the browser. You are a small white duckling with a broken red umbrella in a valley that everyone left. Glide on warm air, fight with the umbrella, explore a flooded swamp and an empty city at dusk. A metroidvania for keyboard, gamepad or touch.",
    },
    "web_good_boy": {
        "TITLE": "The Good Boy", "WHERE": "72% 60%", "cover": "cover_good_boy.png", "args": ["--", "--boss=good_boy"],
        "HEAD": "<h1>The Good Boy<small>He has waited at this bus stop for thirty years.</small></h1>",
        "TIPS": '<p id="tips">Open the umbrella just as he strikes, and he loses his balance. When he falls, hit the buckle of his collar. To fight again, pause the game.</p>',
        "ABOUT": "A playable boss fight from a pixel art adventure game, in the browser. You are a small white duckling with a red umbrella, facing a giant golden retriever at an old bus stop at dusk. Parry with the umbrella, then break his collar. For keyboard, gamepad or touch.",
    },
}
HOW = """LAST MIGRATION

Move and aim    Arrows or WASD      Left stick
Jump            Z or Space          A
Attack          X or J              X
Umbrella        C or K              RT or RB
Dash            Shift or L          B
Eat to heal     V or I (hold)       Y
Read, sleep     Up                  Up
Pause           Esc                 Start

Your journey is saved at every nest and every door.
"""


def lighter():
    """A copy of the game for the browser, with smaller music. Everybody has to download all of it first."""
    copy = os.path.join(OUT, "web_source")
    shutil.rmtree(copy, ignore_errors=True)
    shutil.copytree(ROOT, copy, ignore=shutil.ignore_patterns(".git", "build", "tests", "docs"))
    for f in os.listdir(os.path.join(copy, "music")):
        if f.endswith(".ogg"):
            new = os.path.join(copy, "music", f)
            subprocess.run(["ffmpeg", "-y", "-v", "error", "-i", os.path.join(ROOT, "music", f), "-c:a", "libvorbis", "-q:a", WEB_MUSIC, new], check=True)
    subprocess.run(["godot", "--headless", "--path", copy, "--import"], capture_output=True)
    return copy


def export(preset, file, root=ROOT):
    path = os.path.join(OUT, file)
    shutil.rmtree(os.path.dirname(path), ignore_errors=True)
    os.makedirs(os.path.dirname(path))
    run = subprocess.run(["godot", "--headless", "--path", root, "--export-release", preset, path], capture_output=True, text=True)
    if not os.path.exists(path):
        sys.exit("The %s export failed:\n%s" % (preset, run.stderr[-1500:]))
    return path


def pack(folder, name, extra=""):
    """A zip file with the game and a page on how to play it."""
    zip_path = os.path.join(OUT, name)
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, compresslevel=6) as z:
        for f in os.listdir(folder):
            info = zipfile.ZipInfo.from_file(os.path.join(folder, f), "Last Migration/" + f)
            info.compress_type = zipfile.ZIP_DEFLATED
            info.external_attr = 0o755 << 16
            with open(os.path.join(folder, f), "rb") as src:
                z.writestr(info, src.read())
        z.writestr("Last Migration/How to play.txt", HOW + extra)
    print("%s  %.0f MB" % (zip_path, os.path.getsize(zip_path) / 1e6))


if "windows" in WANT:
    pack(os.path.dirname(export("Windows", "windows/LastMigration.exe")), "LastMigration-Windows.zip",
         "\nWindows may warn you, because this game has no paid signature. Choose More info, then Run anyway.\n")
if "linux" in WANT:
    pack(os.path.dirname(export("Linux", "linux/LastMigration.x86_64")), "LastMigration-Linux.zip")
if "mac" in WANT:
    print(export("macOS", "mac/LastMigration-Mac.zip"))
if "web" in WANT:
    raw = os.path.dirname(export("Web", "web_raw/index.html", lighter()))
    web = os.path.join(OUT, "web")
    shutil.rmtree(web, ignore_errors=True)
    os.makedirs(web)
    shutil.copy(os.path.join(raw, "index.js"), os.path.join(web, "game.js"))
    shutil.copy(os.path.join(raw, "index.pck"), os.path.join(web, "game.data"))
    for f in ("index.audio.worklet.js", "index.audio.position.worklet.js"):
        shutil.copy(os.path.join(raw, f), os.path.join(web, f.replace("index", "game")))
    data = open(os.path.join(raw, "index.wasm"), "rb").read()
    parts = []
    for i in range(0, len(data), PART):
        parts.append("engine%d.data" % len(parts))
        open(os.path.join(web, parts[-1]), "wb").write(data[i:i + PART])
    sizes = {f: os.path.getsize(os.path.join(web, f)) for f in parts + ["game.data"]}
    shutil.rmtree(os.path.join(OUT, "web_source"))
    for name, about in PAGES.items():
        folder = os.path.join(OUT, name)
        if folder != web:
            shutil.rmtree(folder, ignore_errors=True)
            shutil.copytree(web, folder)
        page = open(os.path.join(ROOT, "tools", "web", "index.html")).read()
        page = page.replace("/*PARTS*/[]", json.dumps(parts)).replace("/*SIZES*/{}", json.dumps(sizes)).replace("/*ARGS*/[]", json.dumps(about["args"]))
        page = page.replace("/*WHERE*/50% 55%", about["WHERE"]).replace("/*TITLE*/", about["TITLE"]).replace("/*ABOUT*/", about["ABOUT"])
        for part in ("HEAD", "TIPS"):
            page = page.replace("<!--%s-->" % part, about[part])
        open(os.path.join(folder, "index.html"), "w").write(page)
        shutil.copy(os.path.join(ROOT, "tools", "web", about["cover"]), os.path.join(folder, "cover.png"))
        print("%s  %.0f MB" % (folder, sum(os.path.getsize(os.path.join(folder, f)) for f in os.listdir(folder)) / 1e6))
