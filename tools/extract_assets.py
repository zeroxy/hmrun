#!/usr/bin/env python3
"""Extract production sprites/backgrounds from the concept sheets."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter
import numpy as np
import shutil
from scipy import ndimage
import wave
import math
import struct

ROOT = Path(__file__).resolve().parents[1]
CONCEPT = ROOT / "assets" / "concept"
PNG = ROOT / "assets" / "png"
OUT = ROOT / "godot" / "assets"


def ensure_dirs():
    for name in ["backgrounds", "characters", "faces", "items", "ui", "audio"]:
        (OUT / name).mkdir(parents=True, exist_ok=True)


def remove_cream_bg(im: Image.Image, threshold=24) -> Image.Image:
    """Make the pale cream sheet background transparent with a soft edge."""
    rgb = np.array(im.convert("RGB")).astype(np.int16)
    h, w, _ = rgb.shape
    corners = np.concatenate([
        rgb[:24, :24].reshape(-1, 3), rgb[:24, -24:].reshape(-1, 3),
        rgb[-24:, :24].reshape(-1, 3), rgb[-24:, -24:].reshape(-1, 3),
    ])
    bg = np.median(corners, axis=0)
    dist = np.sqrt(((rgb - bg) ** 2).sum(axis=2))
    alpha = np.clip((dist - threshold) * 7, 0, 255).astype(np.uint8)
    # Remove soft drop shadows: pale, low-saturation pixels near the background.
    mx = rgb.max(axis=2)
    mn = rgb.min(axis=2)
    shadow = (dist < 72) & ((mx - mn) < 42) & (mx > 205)
    alpha[shadow] = 0
    # Remove flat sheet drop-shadows along the bottom of a crop.
    labels, count = ndimage.label(alpha > 24)
    for idx, sl in enumerate(ndimage.find_objects(labels), 1):
        comp_h = sl[0].stop - sl[0].start
        comp_w = sl[1].stop - sl[1].start
        if sl[0].stop > h * 0.82 and comp_h < 42 and comp_w > 75:
            alpha[labels == idx] = 0
    out = Image.fromarray(np.dstack([rgb.astype(np.uint8), alpha]), "RGBA")
    out.putalpha(out.getchannel("A").filter(ImageFilter.GaussianBlur(0.7)))
    return out


def crop_sprite(sheet: Path, box, dst: Path, max_size=(512, 512)):
    im = Image.open(sheet).convert("RGB").crop(box)
    im = remove_cream_bg(im)
    bbox = im.getchannel("A").getbbox()
    if bbox:
        pad = 8
        bbox = (max(0, bbox[0] - pad), max(0, bbox[1] - pad),
                min(im.width, bbox[2] + pad), min(im.height, bbox[3] + pad))
        im = im.crop(bbox)
    im.thumbnail(max_size, Image.LANCZOS)
    im.save(dst, optimize=True)
    print(dst.relative_to(ROOT), im.size)


def extract_characters():
    sheet = PNG / "05-taekwondo-actions.png"
    poses = {
        "run": (120, 130, 575, 700),
        "jump": (720, 90, 1105, 640),
        "double_jump": (1240, 35, 1660, 690),
        "punch": (55, 725, 650, 1295),
        "dizzy": (650, 725, 1180, 1285),
        "celebrate": (1230, 700, 1690, 1305),
    }
    for name, box in poses.items():
        crop_sprite(sheet, box, OUT / "characters" / f"{name}.png", (560, 560))

    # Pink companion candidate from the item sheet.
    crop_sprite(PNG / "04-items-obstacles-ui.png", (20, 95, 255, 380),
                OUT / "characters" / "pet.png", (320, 320))

    # Boss: full-body crop from the title background, where he is already flying away.
    title = Image.open(CONCEPT / "media-generation-use-the-first-image-as-the-ex-0-dd7ca86b-67e4-48e4-8b21-c699cd0550b6.webp").convert("RGB")
    boss = title.crop((1805, 75, 2048, 340)).resize((512, 512), Image.LANCZOS).convert("RGBA")
    mask = Image.new("L", (512, 512), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse((8, 8, 504, 504), fill=255)
    boss.putalpha(mask.filter(ImageFilter.GaussianBlur(1.2)))
    ring = ImageDraw.Draw(boss)
    ring.ellipse((8, 8, 504, 504), outline=(255, 243, 214, 255), width=12)
    boss.save(OUT / "characters" / "boss.png", optimize=True)
    print("godot/assets/characters/boss.png", boss.size)


def extract_faces():
    sheet = Image.open(PNG / "03-expression-placeholders.png").convert("RGB")
    heads = {
        "happy": (103, 255, 508, 762),
        "excited": (599, 255, 1004, 761),
        "surprised": (1092, 255, 1496, 762),
        "determined": (59, 848, 537, 1354),
        "dizzy": (599, 843, 1005, 1354),
        "wink": (1092, 852, 1524, 1356),
    }
    for name, (x1, y1, x2, y2) in heads.items():
        w, h = x2 - x1, y2 - y1
        cx = (x1 + x2) // 2
        cy = int(y1 + h * 0.64)
        r = int(w * 0.40)
        face = sheet.crop((cx - r, cy - r, cx + r, cy + r)).resize((320, 320), Image.LANCZOS).convert("RGBA")
        mask = Image.new("L", (320, 320), 0)
        md = ImageDraw.Draw(mask)
        md.ellipse((4, 4, 316, 316), fill=255)
        face.putalpha(mask.filter(ImageFilter.GaussianBlur(1.0)))
        face.save(OUT / "faces" / f"{name}.png", optimize=True)
        print(f"godot/assets/faces/{name}.png", face.size)


def extract_items():
    sheet = PNG / "04-items-obstacles-ui.png"
    items = {
        "jelly_pink": (650, 90, 845, 305),
        "jelly_mint": (830, 95, 1020, 310),
        "jelly_star": (1020, 75, 1265, 325),
        "heart": (1265, 95, 1490, 315),
        "magnet": (1485, 65, 1770, 360),
        "mushroom": (70, 370, 455, 750),
        "shoes": (500, 360, 965, 710),
        "wafer": (940, 350, 1340, 705),
        "cookie_block": (1360, 370, 1765, 715),
        "barrier": (65, 725, 485, 1025),
        "marshmallow": (560, 705, 885, 1010),
        "crystal": (950, 690, 1320, 1020),
        "flag": (1370, 680, 1720, 1055),
        "button_pause": (145, 1000, 450, 1315),
        "button_jump": (600, 980, 960, 1340),
        "button_slide": (1100, 975, 1475, 1350),
    }
    for name, box in items.items():
        crop_sprite(sheet, box, OUT / "items" / f"{name}.png", (384, 384))


BG_SHEETS = [
    "media-generation-10-apk-2-use-the-first-image-0-2b5afcdc-6e9b-4f56-a6fb-ab5a5068b6ef.webp",
    "media-generation-10-apk-2-use-the-first-image-0-efe5dab5-4d7f-41b1-a423-c0b62806ce34.webp",
    "media-generation-10-apk-2-use-the-first-image-0-34824d9f-ca97-4dc5-a37d-2fc6aa8bf3bb.webp",
    "media-generation-10-apk-2-use-the-first-image-0-2a00ef1b-1eac-4b6a-8e7b-1d93576d2d9c.webp",
]


def extract_backgrounds():
    stage = 1
    for sheet_name in BG_SHEETS:
        im = Image.open(CONCEPT / sheet_name).convert("RGB")
        strip_h = im.height // 3
        for i in range(3):
            strip = im.crop((0, i * strip_h, im.width, (i + 1) * strip_h))
            if stage <= 10:
                dst = OUT / "backgrounds" / f"stage{stage:02d}.jpg"
            elif stage == 11:
                dst = OUT / "backgrounds" / "boss_arena.jpg"
            else:
                dst = OUT / "backgrounds" / "victory.jpg"
            strip.save(dst, quality=90, optimize=True)
            print(dst.relative_to(ROOT), strip.size)
            stage += 1

    # Title background without baked buttons, plus logo and intro panels.
    title_bg = Image.open(CONCEPT / "media-generation-use-the-first-image-as-the-ex-0-dd7ca86b-67e4-48e4-8b21-c699cd0550b6.webp").convert("RGB")
    title_bg.save(OUT / "ui" / "title_bg.jpg", quality=92, optimize=True)
    shutil.copy2(PNG / "09-title-logo.png", OUT / "ui" / "title_logo.png")
    shutil.copy2(PNG / "08-title-screen.png", OUT / "ui" / "title_screen.png")
    intro = Image.open(PNG / "06-intro-storyboard.png").convert("RGB")
    panel_w = intro.width // 4
    for i in range(4):
        panel = intro.crop((i * panel_w, 0, (i + 1) * panel_w, intro.height))
        panel.save(OUT / "ui" / f"intro{i + 1}.jpg", quality=90, optimize=True)
        print(f"godot/assets/ui/intro{i + 1}.jpg", panel.size)

    # App icon from the punch pose on a candy-pink disc.
    punch = Image.open(OUT / "characters" / "punch.png").convert("RGBA")
    icon = Image.new("RGBA", (512, 512), (255, 123, 172, 255))
    d = ImageDraw.Draw(icon)
    d.ellipse((18, 18, 494, 494), fill=(142, 216, 255, 255), outline=(255, 255, 255, 255), width=14)
    punch.thumbnail((430, 430), Image.LANCZOS)
    icon.alpha_composite(punch, ((512 - punch.width) // 2, (512 - punch.height) // 2 + 18))
    icon.save(OUT / "ui" / "icon.png", optimize=True)
    print("godot/assets/ui/icon.png", icon.size)


def write_wav(path: Path, samples, rate=44100):
    frames = b"".join(struct.pack("<h", int(max(-1, min(1, s)) * 32767)) for s in samples)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(rate)
        wf.writeframes(frames)


def tone(freq_a, freq_b, dur, vol=0.35, wave_type="sine"):
    rate = 44100
    out = []
    for i in range(int(rate * dur)):
        t = i / rate
        f = freq_a + (freq_b - freq_a) * (i / max(1, rate * dur - 1))
        phase = 2 * math.pi * f * t
        if wave_type == "square":
            v = 1 if math.sin(phase) >= 0 else -1
            v *= 0.45
        elif wave_type == "noise":
            v = math.sin(phase * 13.7) * math.sin(phase * 3.1)
        else:
            v = math.sin(phase)
        env = min(1, i / 600) * (1 - i / (rate * dur)) ** 0.7
        out.append(v * vol * env)
    return out


def synth_audio():
    sounds = {
        "jump.wav": tone(420, 880, 0.18, 0.32),
        "double_jump.wav": tone(620, 1240, 0.20, 0.32),
        "punch.wav": tone(180, 55, 0.16, 0.55, "noise"),
        "break.wav": tone(900, 180, 0.28, 0.42, "square"),
        "collect.wav": tone(880, 1560, 0.14, 0.30),
        "hurt.wav": tone(320, 120, 0.28, 0.42, "square"),
        "button.wav": tone(660, 990, 0.10, 0.28),
        "clear.wav": tone(523, 523, 0.16, 0.32) + tone(659, 659, 0.16, 0.32) + tone(784, 784, 0.16, 0.32) + tone(1046, 1046, 0.34, 0.36),
        "pop.wav": tone(300, 1400, 0.22, 0.45),
    }
    for name, samples in sounds.items():
        write_wav(OUT / "audio" / name, samples)
        print(f"godot/assets/audio/{name}")

    # Gentle 8-second chiptune loop, C major pentatonic.
    notes = [523, 587, 659, 784, 659, 587, 523, 587, 659, 784, 880, 784, 659, 587, 523, 0,
             523, 587, 659, 784, 659, 587, 440, 587, 523, 587, 659, 587, 523, 0, 0, 0]
    bgm = []
    for n in notes:
        if n == 0:
            bgm += [0] * int(44100 * 0.25)
        else:
            bgm += tone(n, n, 0.25, 0.16, "square")
    write_wav(OUT / "audio" / "bgm.wav", bgm)
    print("godot/assets/audio/bgm.wav")


if __name__ == "__main__":
    ensure_dirs()
    extract_characters()
    extract_faces()
    extract_items()
    extract_backgrounds()
    synth_audio()
