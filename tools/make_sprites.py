"""Cắt các tấm ảnh trong art_src thành sprite trong assets. Chạy: python tools/make_sprites.py"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parent.parent
SRC, OUT = ROOT / "art_src", ROOT / "assets"


def keyed(name):
    """Bỏ nền hồng cánh sen và viền hồng sót lại."""
    a = np.array(Image.open(SRC / name).convert("RGBA")).astype(int)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    bg = (r > 170) & (b > 170) & (g < 110)
    fringe = (r - g > 70) & (b - g > 70) & (r > 110) & (b > 110) & (abs(r - b) < 70)
    for _ in range(3):
        near = bg.copy()
        for axis in (0, 1):
            for step in (1, -1):
                near |= np.roll(bg, step, axis)
        bg |= near & fringe
    a[bg, 3] = 0
    return Image.fromarray(a.astype(np.uint8))


def shrink(im, factor, colors=32):
    size = (max(1, round(im.width * factor)), max(1, round(im.height * factor)))
    # nhân alpha trước khi thu nhỏ để màu nền không loang vào viền
    small = im.convert("RGBa").resize(size, Image.BOX).convert("RGBA")
    alpha = small.getchannel("A").point(lambda v: 255 if v > 127 else 0)
    rgb = small.convert("RGB").quantize(colors, dither=Image.Dither.NONE).convert("RGB")
    rgb.putalpha(alpha)
    return rgb


def cell(im, cols, rows, c, r):
    w, h = im.width / cols, im.height / rows
    return im.crop((round(c * w), round(r * h), round((c + 1) * w), round((r + 1) * h)))


def trimmed(im):
    return im.crop(im.getchannel("A").point(lambda v: 255 if v > 127 else 0).getbbox())


def save(im, name):
    im.save(OUT / f"{name}.png")


def main():
    OUT.mkdir(exist_ok=True)

    # người chơi: hai bộ nam, hai bộ nữ; cùng một hệ số thu để cỡ bằng nhau
    for sheet in ["m0", "m1", "f0", "f1"]:
        hero = keyed(f"look_{sheet}.jpg")
        for r, facing in enumerate(["down", "up", "side"]):
            cells = [cell(hero, 3, 3, c, r) for c in range(3)]
            boxes = [trimmed(c).size for c in cells]
            width = max(w for w, _ in boxes)
            height = max(h for _, h in boxes)
            for c, frame in enumerate(cells):
                box = trimmed(frame)
                canvas = Image.new("RGBA", (width, height))
                canvas.paste(box, ((width - box.width) // 2, height - box.height))
                save(shrink(canvas, 48 / 312), f"look_{sheet}_{facing}_{c}")

    npc = keyed("npc.jpg")
    for name, x0, x1 in [("ba", 40, 340), ("thoren", 345, 715), ("banhmi", 722, 1000), ("laochai", 1010, 1360)]:
        save(shrink(trimmed(npc.crop((x0, 0, x1, npc.height))), 50 / 470), name)

    # cắt đối xứng quanh cửa để cửa nằm đúng giữa sprite
    houses = keyed("houses.jpg")
    for name, box, door in [("house_nha", (0, 0, 512, 450), 256), ("house_thoren", (512, 0, 1024, 450), 756),
                            ("house_banhmi", (0, 455, 512, 1024), 259), ("house_laochai", (512, 455, 1024, 1024), 760)]:
        part = houses.crop(box)
        left, top, right, bottom = part.getchannel("A").point(lambda v: 255 if v > 127 else 0).getbbox()
        d = door - box[0]
        half = max(d - left, right - d)
        save(shrink(part.crop((d - half, top, d + half, bottom)), 0.55, 96), name)

    nature = keyed("nature.jpg")
    items = [("oak", 0, 0, 96), ("pine", 1, 0, 104), ("apple", 2, 0, 92), ("bush", 0, 1, 30), ("rock", 1, 1, 24),
             ("well", 2, 1, 80), ("board", 0, 2, 56), ("stone", 1, 2, 76), ("fence", 2, 2, None)]
    for name, c, r, height in items:
        t = trimmed(cell(nature, 3, 3, c, r))
        save(shrink(t, height / t.height if height else 32 / (t.width - 32)), name)

    crops = keyed("crops.jpg")
    for n, (x0, x1, width) in enumerate([(60, 260, 16), (280, 520, 18), (540, 860, 28), (880, 1340, 31)]):
        t = trimmed(crops.crop((x0, 0, x1, crops.height)))
        save(shrink(t, width / t.width, 24), f"crop_{n}")

    faces = keyed("portraits.jpg")
    names = [["an", "ba", "thoren", "banhmi"], ["laochai", "na", "truonglang", "me"]]
    for r, row in enumerate(names):
        for c, name in enumerate(row):
            t = trimmed(cell(faces, 4, 2, c, r))
            f = shrink(t, 56 / max(t.size), 48)
            box = Image.new("RGBA", (56, 56))
            box.paste(f, ((56 - f.width) // 2, 56 - f.height))
            save(box, f"face_{name}")

    npc2 = keyed("npc2.jpg")
    for name, x0, x1, height in [("na", 40, 340, 40), ("truonglang", 350, 660, 52), ("me", 700, 1050, 54), ("muc", 1070, 1340, 22)]:
        t = trimmed(npc2.crop((x0, 0, x1, npc2.height)))
        save(shrink(t, height / t.height), name)

    items = keyed("items.jpg")
    for n, name in enumerate(["pumpkin", "fish", "letter", "coin", "ring", "can", "seed", "rod", "journal", "page", "lantern", "alert"]):
        t = trimmed(cell(items, 4, 3, n % 4, n // 4))
        save(shrink(t, 20 / max(t.size), 24), f"item_{name}")

    clues = keyed("items2.jpg")
    for name, x0, x1 in [("measure", 60, 520), ("rune", 560, 820), ("note", 900, 1260)]:
        t = trimmed(clues.crop((x0, 0, x1, clues.height)))
        save(shrink(t, 20 / max(t.size), 24), f"item_{name}")

    # dân làng mới: sprite toàn thân, chân dung cắt từ nửa trên của chính sprite đó
    npc3 = keyed("npc3.jpg")
    people = [("tuu", 30, 300, 0, 50), ("vai", 310, 560, 0, 49), ("phong", 580, 830, 0, 50), ("thi", 840, 1100, 0, 50),
              ("tinh", 1110, 1360, 0, 52), ("moc", 40, 312, 1, 52), ("cang", 313, 570, 1, 54), ("lang", 580, 845, 1, 50),
              ("ngai", 848, 1100, 1, 46), ("bin", 1120, 1360, 1, 40)]
    for name, x0, x1, row, height in people:
        t = trimmed(npc3.crop((x0, row * 384, x1, (row + 1) * 384)))
        save(shrink(t, height / t.height), name)
        side = min(t.width, round(t.height * 0.64))
        head = t.crop(((t.width - side) // 2, 0, (t.width - side) // 2 + side, side))
        save(shrink(head, 56 / side, 48), f"face_{name}")

    big = keyed("buildings2.jpg")
    for name, box, height in [("windmill", (0, 0, 512, 512), 160), ("chapel", (512, 0, 1024, 512), 150),
                              ("tavern", (0, 515, 512, 1024), 150), ("stall", (512, 560, 1024, 1024), 84)]:
        t = trimmed(big.crop(box))
        save(shrink(t, height / t.height, 96), name)

    # cạnh rào dọc dùng riêng một cọc, lấy từ đoạn rào ngang
    with Image.open(OUT / "fence.png") as f:
        save(f.crop((0, 0, 7, f.height)).copy(), "fence_post")

    tools = keyed("tools.jpg")
    for n, (name, side) in enumerate([("hoe", 30), ("sickle", 26), ("can", 24), ("rod", 40)]):
        t = trimmed(cell(tools, 4, 2, n, 0))
        save(shrink(t, side / max(t.size), 24), f"hold_{name}")
        if name in ("hoe", "sickle"):
            save(shrink(t, 20 / max(t.size), 24), f"item_{name}")
    for n, name, side in [(0, "bobber", 11), (1, "cursor", 32), (3, "slot", 28)]:
        t = trimmed(cell(tools, 4, 2, n, 1))
        save(shrink(t, side / max(t.size), 24), name)

    more = keyed("crops2.jpg")
    for r, kind in enumerate(["turnip", "carrot", "corn", "berry"]):
        for c, (name, side) in enumerate([(f"grow_{kind}", 24), (f"ripe_{kind}", 28), (f"item_{kind}", 20), (f"item_seed_{kind}", 20)]):
            t = trimmed(cell(more, 4, 4, c, r))
            save(shrink(t, side / max(t.size), 24), name)
    wild = keyed("wild.jpg")
    for n, (name, side) in enumerate([("wild_weeds", 28), ("wild_rock", 28), ("wild_stump", 30), ("item_wood", 20), ("item_stone", 20), ("item_bag", 20)]):
        t = trimmed(cell(wild, 3, 2, n % 3, n // 3))
        save(shrink(t, side / max(t.size), 24), name)

    goods = keyed("goods3.jpg")
    for n, name in enumerate(["carp", "catfish", "goldfish", "egg", "milk", "wool"]):
        c = cell(goods, 3, 2, n % 3, n // 3)
        # ảnh gốc có vạch chia ô màu đen nên lùi vào trong
        t = trimmed(c.crop((14, 14, c.width - 14, c.height - 14)))
        save(shrink(t, 20 / max(t.size), 24), f"item_{name}")
    for room in ["nha", "thoren", "banhmi", "laochai"]:
        im = Image.open(SRC / f"room_{room}.jpg").convert("RGB")
        # tô tối phần nền trắng/đen bên ngoài tường
        for corner in [(0, 0), (im.width - 1, 0), (0, im.height - 1), (im.width - 1, im.height - 1)]:
            ImageDraw.floodfill(im, corner, (18, 12, 16), thresh=60)
        save(im.resize((480, 358), Image.BOX).quantize(64, dither=Image.Dither.NONE).convert("RGB"), f"room_{room}")

    zoo = keyed("animals.jpg")
    for n, (name, height) in enumerate([("chicken", 20), ("cow", 40), ("sheep", 32), ("dog", 30),
                                        ("grave", 28), ("fountain", 56), ("boat", 34), ("scarecrow", 52)]):
        t = trimmed(cell(zoo, 4, 2, n % 4, n // 4))
        save(shrink(t, height / t.height, 32), name)

    decor = keyed("decor.jpg")
    for n, (name, height) in enumerate([("shrine", 84), ("barrel", 32), ("crates", 42), ("hay", 38), ("lamp", 66), ("sign", 48),
                                        ("cart", 36), ("bench", 30), ("tuft", 13), ("flower_white", 17), ("flower_pink", 17), ("mushroom", 16)]):
        t = trimmed(cell(decor, 4, 3, n % 4, n // 4))
        save(shrink(t, height / t.height, 24), name)

    ground = Image.open(SRC / "ground2.jpg").convert("RGB")
    for name, box, size, tint in [("grass", (70, 90, 330, 350), 96, (1.12, 1.12, 0.92)), ("path", (530, 90, 690, 250), 96, (1.22, 1.2, 1.15)),
                                  ("water", (810, 20, 1190, 400), 96, (1.25, 1.2, 1.1)), ("plank", (60, 470, 340, 750), 96, (1.0, 1.0, 1.0)),
                                  ("soil_dry", (500, 525, 700, 725), 32, (1.0, 1.0, 1.0)), ("soil_wet", (900, 525, 1100, 725), 32, (1.05, 1.0, 1.0))]:
        a = np.clip(np.array(ground.crop(box)) * np.array(tint), 0, 255).astype(np.uint8)
        patch = Image.fromarray(a).resize((size, size), Image.BOX)
        save(patch.quantize(14, dither=Image.Dither.NONE).convert("RGB"), name)

    save(Image.open(SRC / "frame.jpg").convert("RGB").resize((64, 64), Image.BOX).quantize(16, dither=Image.Dither.NONE).convert("RGB"), "frame")

    # tranh minh hoạ: cùng lưới pixel 640x360 với game
    scenes = [("scene_well.jpg", "scene_well"),
              ("cutscene_m.jpg", "scene_cart_m"), ("cutscene_f.jpg", "scene_cart_f"),
              ("scene_letter_m.jpg", "scene_letter_m"), ("scene_letter_f.jpg", "scene_letter_f"),
              ("end_stay.jpg", "scene_stay_m"), ("end_stay_f.jpg", "scene_stay_f"),
              ("end_break.jpg", "scene_break_m"), ("end_break_f.jpg", "scene_break_f"),
              ("end_together.jpg", "scene_together_m"), ("end_together_f.jpg", "scene_together_f")]
    for src, name in scenes:
        im = Image.open(SRC / src).convert("RGB")
        im = im.resize((round(im.width * 360 / im.height), 360), Image.BOX)
        left = (im.width - 640) // 2
        save(im.crop((left, 0, left + 640, 360)).quantize(96, dither=Image.Dither.NONE).convert("RGB"), name)


    catalog()


def catalog():
    """Ghi danh mục asset để nhìn là biết đã có gì."""
    groups = [("look_", "Người chơi (tóc và áo tô màu đánh dấu)"), ("face_", "Chân dung"), ("house_", "Nhà"), ("item_", "Vật phẩm"),
              ("crop_", "Cây trồng"), ("scene_", "Tranh truyện"), ("room_", "Trong nhà"), ("", "Dân làng, cảnh vật, nền, giao diện")]
    left = sorted(p.stem for p in OUT.glob("*.png"))
    lines = ["# Danh mục asset", "", "Tự sinh bởi `tools/make_sprites.py`, đừng sửa tay.", "",
             "Quy tắc: mọi thứ người chơi thấy hoặc cầm đều có ảnh pixel art riêng trong `assets/`.",
             "Thêm món mới: vẽ tấm ảnh nền hồng #FF00FF bằng j97 (đính kèm ảnh cũ làm mẫu) vào `art_src/`,",
             "thêm một dòng cắt trong script rồi chạy lại. 32px = một ô."]
    for prefix, title in groups:
        names = [n for n in left if n.startswith(prefix)]
        left = [n for n in left if n not in names]
        lines += ["", f"## {title} ({len(names)})", "", "| Tên | Cỡ (px) |", "|---|---|"]
        for n in names:
            with Image.open(OUT / f"{n}.png") as im:
                lines.append(f"| `{n}` | {im.width}×{im.height} |")
    (ROOT / "ASSETS.md").write_text("\n".join(lines) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
