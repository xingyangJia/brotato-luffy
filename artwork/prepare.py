"""Crop the atlas into game textures and lay out the Workshop cover."""

from pathlib import Path
import os

from PIL import Image, ImageDraw, ImageFont, ImageOps


ROOT = Path(__file__).resolve().parents[1]
ART = ROOT / "mods-unpacked" / "StrawHat-Luffy" / "art"
WORKSHOP = ROOT / "workshop"
FONTS = Path(os.environ.get("WINDIR", "C:/Windows")) / "Fonts"
ATLAS = Path(__file__).with_name("strawhat_atlas.png")
LANCZOS = Image.Resampling.LANCZOS


def crop_sprite(atlas, box):
    cell = atlas.crop(box)
    alpha = cell.getchannel("A").point(lambda value: 255 if value >= 24 else 0)
    left, top, right, bottom = alpha.getbbox()
    return cell.crop((left - 2, top - 2, right + 2, bottom + 2))


def game_texture(sprite, canvas_size, fit_size, bottom=None):
    fitted = ImageOps.contain(sprite, fit_size, LANCZOS)
    canvas = Image.new("RGBA", canvas_size)
    x = (canvas.width - fitted.width) // 2
    y = (canvas.height - fitted.height) // 2 if bottom is None else bottom - fitted.height
    canvas.alpha_composite(fitted, (x, y))
    return canvas


def draw_cover(body, fist):
    cover = Image.new("RGBA", (512, 512), "#1f1520")
    draw = ImageDraw.Draw(cover)
    draw.rounded_rectangle((13, 13, 498, 498), radius=28, fill="#381c31", outline="#9b503e", width=2)
    for radius in range(173, 49, -1):
        light = (173 - radius) / 123
        color = (int(95 + 57 * light), int(43 + 20 * light), int(55 - 10 * light))
        draw.ellipse((235 - radius, 208 - radius, 235 + radius, 208 + radius), fill=color)
    draw.arc((48, 21, 422, 395), 205, 337, fill="#ec9a57", width=2)
    draw.arc((48, 21, 422, 395), 12, 144, fill="#824737", width=2)
    for x, y, radius in [(74, 133, 9), (417, 94, 11), (451, 147, 5), (92, 304, 5), (361, 79, 4)]:
        draw.polygon((x, y - radius, x + radius // 2, y, x, y + radius, x - radius // 2, y),
                     fill="#ffc66b")

    ink = "#191519"
    draw.line((284, 246, 379, 226), fill=ink, width=47)
    draw.line((284, 246, 379, 226), fill="#f3ad68", width=32)
    draw.line((287, 255, 380, 235), fill="#dc9254", width=11)
    draw.line((430, 174, 462, 154), fill="#f7b261", width=4)
    draw.line((448, 191, 474, 181), fill="#f7b261", width=3)
    draw.line((451, 252, 479, 260), fill="#ed8e53", width=3)
    cover.alpha_composite(ImageOps.contain(body, (299, 307), LANCZOS), (61, 39))
    cover.alpha_composite(ImageOps.contain(fist, (126, 107), LANCZOS), (340, 165))

    draw.rounded_rectangle((44, 353, 468, 481), radius=18, fill="#241824", outline="#ad5b44", width=2)
    title = ImageFont.truetype(str(FONTS / "msyhbd.ttc"), 60)
    draw.text((256, 417), "草帽路飞", font=title, anchor="mm", fill="#ffda86",
              stroke_width=1, stroke_fill="#ffda86")
    return cover.convert("RGB")


def prepare_gear_bodies():
    with Image.open(Path(__file__).with_name("gear_forms.png")) as atlas:
        forms = (("boundman", (109, 102)), ("snakeman", (91, 110)), ("fifth", (110, 110)))
        for index, (name, fit) in enumerate(forms):
            cell_width = atlas.width // len(forms)
            box = (index * cell_width, 0, (index + 1) * cell_width, atlas.height)
            body = crop_sprite(atlas, box)
            game_texture(body, (150, 150), fit, bottom=108).save(ART / f"gear_{name}.png")


def prepare_gear_equipment():
    icons = (
        "gatling", "axe", "bazooka", "steam_bracers",
        "boxing_wraps", "iron_sandals", "anchor_pendant", "sea_chart",
        "bento_box", "tattered_cape", "beat_shell", "palm",
    )
    with Image.open(Path(__file__).with_name("equipment_atlas.png")) as atlas:
        for index, name in enumerate(icons):
            row, column = divmod(index, 4)
            box = (
                column * atlas.width // 4,
                row * atlas.height // 3,
                (column + 1) * atlas.width // 4,
                (row + 1) * atlas.height // 3,
            )
            sprite = crop_sprite(atlas, box)
            if name != "palm":
                game_texture(sprite, (96, 96), (88, 88)).save(ART / f"gear_{name}_icon.png")
            if name in ("axe", "palm"):
                game_texture(sprite, (100, 50), (54, 40)).save(ART / f"gear_{name}_sprite.png")


def prepare_emblems(atlas_name, prefix, names):
    with Image.open(Path(__file__).with_name(atlas_name)) as atlas:
        for index, name in enumerate(names):
            row, column = divmod(index, 3)
            cell = (
                column * atlas.width // 3, row * atlas.height // 2,
                (column + 1) * atlas.width // 3, (row + 1) * atlas.height // 2,
            )
            game_texture(crop_sprite(atlas, cell), (96, 96), (88, 88)).save(ART / f"{prefix}_{name}.png")


def prepare_character_portrait(name, icon_fit, body_fit):
    with Image.open(Path(__file__).with_name(f"{name}_portrait_v2.png")) as source:
        portrait = crop_sprite(source, (0, 0, source.width, source.height))
    game_texture(portrait, (96, 96), icon_fit).save(ART / f"{name}_icon_v2.png", optimize=True)
    game_texture(portrait, (150, 150), body_fit, bottom=108).save(ART / f"{name}_body_v2.png", optimize=True)


def prepare_zoro():
    prepare_character_portrait("zoro", (86, 88), (103, 104))
    with Image.open(Path(__file__).with_name("zoro_atlas.png")) as atlas:
        names = ("swift", "heavy", "surf_wraps", "honing_stone", "focus")
        for index, name in enumerate(names, start=1):
            row, column = divmod(index, 3)
            box = (
                column * atlas.width // 3, row * atlas.height // 2,
                (column + 1) * atlas.width // 3, (row + 1) * atlas.height // 2,
            )
            art = crop_sprite(atlas, box)
            game_texture(art, (96, 96), (86, 88)).save(ART / f"zoro_{name}_icon.png")
            if name in ("swift", "heavy"):
                length = 48 if name == "swift" else 55
                game_texture(art, (80, 44), (length, 22)).save(ART / f"zoro_{name}_sprite.png")


def prepare_nami():
    prepare_character_portrait("nami", (88, 88), (101, 106))
    names = ("storm", "wind", "condenser", "ledger", "compass")
    with Image.open(Path(__file__).with_name("nami_atlas.png")) as atlas:
        for index, name in enumerate(names, start=1):
            row, column = divmod(index, 3)
            box = (
                column * atlas.width // 3, row * atlas.height // 2,
                (column + 1) * atlas.width // 3, (row + 1) * atlas.height // 2,
            )
            art = crop_sprite(atlas, box)
            game_texture(art, (96, 96), (88, 88)).save(ART / f"nami_{name}_icon.png")
            if name in ("storm", "wind"):
                game_texture(art, (90, 46), (63, 25)).save(ART / f"nami_{name}_sprite.png")


def prepare_sanji():
    names = ("body", "rush", "turn", "insole", "buckle", "combo")
    with Image.open(Path(__file__).with_name("sanji_atlas.png")) as atlas:
        for index, name in enumerate(names):
            row, column = divmod(index, 3)
            cell = (
                column * atlas.width // 3, row * atlas.height // 2,
                (column + 1) * atlas.width // 3, (row + 1) * atlas.height // 2,
            )
            sprite = crop_sprite(atlas, cell)
            icon_name = "sanji_icon.png" if name == "body" else f"sanji_{name}_icon.png"
            game_texture(sprite, (96, 96), (88, 88)).save(ART / icon_name)
            if name == "body":
                game_texture(sprite, (150, 150), (99, 104), bottom=108).save(ART / "sanji_body.png")
            if name in ("rush", "turn"):
                game_texture(sprite, (80, 52), (52, 38)).save(ART / f"sanji_{name}_sprite.png")


def prepare_impact_stencils():
    import math

    tile, samples, frame_count = 128, 3, 16
    center = tile * samples / 2
    atlas = Image.new("RGBA", (tile * frame_count, tile * 5))

    def add_tile(row, column, render):
        mask = Image.new("L", (tile * samples, tile * samples))
        render(ImageDraw.Draw(mask))
        stencil = Image.new("RGBA", (tile, tile), "white")
        stencil.putalpha(mask.resize((tile, tile), LANCZOS))
        atlas.paste(stencil, (column * tile, row * tile))

    def ring(draw):
        r = 62 * samples
        draw.ellipse((center - r, center - r, center + r, center + r), outline=255, width=3 * samples)

    def ticks(draw, count):
        r = 61 * samples
        for i in range(count):
            angle = math.degrees(math.tau * i / count + 0.20)
            draw.arc((center - r, center - r, center + r, center + r), angle, angle + math.degrees(0.38),
                     fill=255, width=2 * samples)

    def spark(draw, rays, progress):
        size = 48.0 * samples
        radius = size * (0.44 + progress * 0.56)
        core = max(0.0, (1.0 - progress * 1.4) * size * 0.21)
        draw.ellipse((center - core, center - core, center + core, center + core), fill=255)
        thickness = round((2.4 * (1.0 - progress) + 0.8) * 2 * samples)
        for ray in range(rays):
            angle = math.tau * ray / rays + math.pi / 4
            x, y = math.cos(angle) * radius, math.sin(angle) * radius
            draw.line((center + x * 0.35, center + y * 0.35, center + x, center + y), fill=255, width=thickness)

    for row, rays in enumerate((2, 3, 4, 6)):
        for frame in range(frame_count):
            progress = frame / (frame_count - 1)
            add_tile(row, frame, lambda draw: spark(draw, rays, progress))
    add_tile(4, 0, ring)
    add_tile(4, 1, lambda draw: ticks(draw, 4))
    add_tile(4, 2, lambda draw: ticks(draw, 6))
    atlas.save(ART / "gear_impact_stencils.png", optimize=True)


def main():
    with Image.open(ATLAS) as atlas:
        body = crop_sprite(atlas, (0, 0, 660, 665))
        fist = crop_sprite(atlas, (660, 0, 1254, 665))
        hat = crop_sprite(atlas, (0, 665, 660, 1254))
        meat = crop_sprite(atlas, (660, 665, 1254, 1254))

    ART.mkdir(parents=True, exist_ok=True)
    WORKSHOP.mkdir(exist_ok=True)
    textures = {
        "strawhat_body": game_texture(body, (150, 150), (91, 103), bottom=108),
        "strawhat_luffy_icon": game_texture(body, (96, 96), (83, 90)),
        "strawhat_fist_sprite": game_texture(fist, (100, 50), (45, 34)),
        "strawhat_fist_icon": game_texture(fist, (96, 96), (81, 75)),
        "strawhat_hat_icon": game_texture(hat, (96, 96), (82, 80)),
        "strawhat_meat_icon": game_texture(meat, (96, 96), (81, 81)),
    }
    for name, texture in textures.items():
        texture.save(ART / (name + ".png"), optimize=True)
    prepare_gear_bodies()
    prepare_gear_equipment()
    prepare_emblems("training_atlas.png", "training", ("armament", "observation", "conqueror", "zoro", "nami", "chopper"))
    prepare_emblems("voyage_atlas.png", "voyage", ("hunt", "escort", "breakout", "meal", "treasure", "blockade"))
    prepare_zoro()
    prepare_nami()
    prepare_sanji()
    prepare_impact_stencils()
    draw_cover(body, fist).save(WORKSHOP / "cover.png", optimize=True)


if __name__ == "__main__":
    main()
