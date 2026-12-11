#!/usr/bin/env python3
"""
Merlin Linux – generator zasobów graficznych.

Z obrazów w artwork/source/ tworzy wszystkie pliki graficzne używane przez
pakiety Merlin Linux: tapety, ikony, motyw ksplash (TDE), motyw TDM, obrazek
boczny KMenu, motyw Plymouth, motyw GRUB i branding Calamares.

Uruchomienie (z katalogu głównego projektu):
    python3 artwork/generate.py
Wymaga: Pillow, czcionki DejaVu (fonts-dejavu-core).
"""
import os
import shutil
from PIL import Image, ImageDraw, ImageFilter, ImageFont, ImageEnhance

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC = os.path.join(ROOT, "artwork", "source")
ART = os.path.join(ROOT, "packages", "merlin-artwork")
CAL = os.path.join(ROOT, "packages", "merlin-calamares-settings")
BASE = os.path.join(ROOT, "packages", "merlin-base-files")

FONT_DIR = "/usr/share/fonts/truetype/dejavu"
F_SANS = os.path.join(FONT_DIR, "DejaVuSans.ttf")
F_SANS_B = os.path.join(FONT_DIR, "DejaVuSans-Bold.ttf")
F_SERIF_BI = os.path.join(FONT_DIR, "DejaVuSerif-BoldItalic.ttf")

# Paleta Merlin Linux (zgodna z tapetami)
BLUE_DARK = (17, 40, 92)
BLUE = (30, 70, 150)
BLUE_LIGHT = (74, 132, 214)
GOLD = (246, 200, 76)
WHITE = (255, 255, 255)


def p(*parts):
    path = os.path.join(*parts)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    return path


def font(path, size):
    return ImageFont.truetype(path, size)


def load(name):
    return Image.open(os.path.join(SRC, name))


def trim_alpha(im, threshold=24):
    """Przycina obraz RGBA do obszaru z istotną kryjącością."""
    a = im.split()[3].point(lambda v: 255 if v > threshold else 0)
    box = a.getbbox()
    return im.crop(box) if box else im


def fit(im, w, h):
    """Skaluje obraz z zachowaniem proporcji tak, by zmieścił się w w x h."""
    im = im.copy()
    im.thumbnail((w, h), Image.LANCZOS)
    return im


def cover(im, w, h):
    """Skaluje i przycina obraz tak, by pokrył cały obszar w x h."""
    s = max(w / im.width, h / im.height)
    r = im.resize((round(im.width * s), round(im.height * s)), Image.LANCZOS)
    x = (r.width - w) // 2
    y = (r.height - h) // 2
    return r.crop((x, y, x + w, y + h))


def vgradient(w, h, top, bottom):
    g = Image.new("RGB", (1, h))
    for y in range(h):
        t = y / max(1, h - 1)
        g.putpixel((0, y), tuple(round(top[i] + (bottom[i] - top[i]) * t) for i in range(3)))
    return g.resize((w, h))


def rounded_panel(w, h, radius, fill, outline=None, outline_width=2, ss=4):
    """Zaokrąglony prostokąt z wygładzaniem (supersampling)."""
    big = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
    d = ImageDraw.Draw(big)
    d.rounded_rectangle((0, 0, w * ss - 1, h * ss - 1), radius * ss, fill=fill,
                        outline=outline, width=outline_width * ss if outline else 0)
    return big.resize((w, h), Image.LANCZOS)


def glass_bar(w, h, fill_top, fill_bottom, alpha=255, radius=None, gloss=True):
    radius = radius if radius is not None else h // 2
    ss = 4
    grad = vgradient(w * ss, h * ss, fill_top, fill_bottom).convert("RGBA")
    mask = Image.new("L", (w * ss, h * ss), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w * ss - 1, h * ss - 1), radius * ss, fill=alpha)
    grad.putalpha(mask)
    if gloss:
        gl = Image.new("RGBA", (w * ss, h * ss), (0, 0, 0, 0))
        ImageDraw.Draw(gl).rounded_rectangle(
            (ss * 2, ss * 1, w * ss - ss * 2, h * ss // 2), radius * ss, fill=(255, 255, 255, 70))
        grad = Image.alpha_composite(grad, gl)
        grad.putalpha(Image.composite(grad.split()[3], Image.new("L", grad.size, 0), mask))
    return grad.resize((w, h), Image.LANCZOS)


def text_shadow(draw_img, xy, text, fnt, fill=WHITE, shadow=(0, 0, 0, 140), anchor="la", blur=3):
    sh = Image.new("RGBA", draw_img.size, (0, 0, 0, 0))
    ImageDraw.Draw(sh).text((xy[0] + 1, xy[1] + 2), text, font=fnt, fill=shadow, anchor=anchor)
    sh = sh.filter(ImageFilter.GaussianBlur(blur))
    draw_img.alpha_composite(sh)
    ImageDraw.Draw(draw_img).text(xy, text, font=fnt, fill=fill, anchor=anchor)


# ---------------------------------------------------------------------------
penguin = trim_alpha(load("merlin-penguin.png").convert("RGBA"))
wordmark = trim_alpha(load("merlin-wordmark.png").convert("RGBA"))

# Głowa pingwina w kapeluszu – na przycisk KMenu i małe ikony
pw, ph = penguin.size
head = trim_alpha(penguin.crop((int(pw * 0.08), 0, int(pw * 0.80), int(ph * 0.55))))
# Okrągły przycisk menu K (szklana kula z Merlinem)
kbutton = trim_alpha(load("kmenu-button.png").convert("RGBA"), threshold=8)


def horizontal_logo(height=400, gap_ratio=0.06):
    pg = fit(penguin, 10_000, height)
    wm = fit(wordmark, 10_000, int(height * 0.62))
    gap = int(height * gap_ratio)
    out = Image.new("RGBA", (pg.width + gap + wm.width, height), (0, 0, 0, 0))
    out.alpha_composite(pg, (0, 0))
    out.alpha_composite(wm, (pg.width + gap, (height - wm.height) // 2))
    return out


logo_h = horizontal_logo(400)

# ---------------------------------------------------------------------------
# 1. Logo, ikony, pixmapy
A = os.path.join(ART, "usr", "share")
penguin.save(p(A, "merlin", "artwork", "merlin-penguin.png"))
wordmark.save(p(A, "merlin", "artwork", "merlin-wordmark.png"))
logo_h.save(p(A, "merlin", "artwork", "merlin-logo-horizontal.png"))
fit(penguin, 256, 256).save(p(A, "pixmaps", "merlin.png"))
fit(kbutton, 256, 256).save(p(A, "pixmaps", "merlin-menu.png"))

for size in (16, 22, 24, 32, 48, 64, 128, 256):
    for name, src in (("merlin", penguin if size >= 32 else kbutton),
                      ("merlin-menu", kbutton),
                      ("start-here-merlin", kbutton)):
        canvas = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        ic = fit(src, size, size)
        canvas.alpha_composite(ic, ((size - ic.width) // 2, (size - ic.height) // 2))
        canvas.save(p(A, "icons", "hicolor", f"{size}x{size}", "apps", f"{name}.png"))

# ---------------------------------------------------------------------------
# 2. Tapety
#    Czyste tła (bez napisu) + dwie tapety z logo od autora grafiki.
#    Domyślna tapeta i tła ekranów startowych są składane z czystego tła
#    i logo w wysokiej rozdzielczości, więc logo zostaje ostre.
def logo_on(bg_name, w=1920, h=1080, logo_height=0.36, y_center=0.42):
    bg = cover(load(bg_name).convert("RGB"), w, h).convert("RGBA")
    lg = horizontal_logo(int(h * logo_height))
    if lg.width > w * 0.86:
        lg = fit(lg, int(w * 0.86), h)
    glow = Image.new("RGBA", bg.size, (0, 0, 0, 0))
    gx, gy = (w - lg.width) // 2, int(h * y_center - lg.height / 2)
    sh = Image.new("RGBA", lg.size, (0, 0, 0, 0))
    sh.putalpha(lg.split()[3].point(lambda v: v * 90 // 255))
    glow.alpha_composite(sh, (gx + 4, gy + 8))
    bg.alpha_composite(glow.filter(ImageFilter.GaussianBlur(14)))
    bg.alpha_composite(lg, (gx, gy))
    return bg.convert("RGB")


WALLS = {
    "merlin-logo-waves.jpg": "wall-logo-waves.jpg",
    "merlin-title-globes.jpg": "wall-title-globes.jpg",
    "merlin-soft.jpg": "bg-soft.jpg",
    "merlin-ribbons.jpg": "bg-ribbons.jpg",
    "merlin-stars.jpg": "bg-stars.jpg",
    "merlin-circles.jpg": "bg-circles.jpg",
    "merlin-space.jpg": "bg-space.jpg",
}
for dst, src in WALLS.items():
    shutil.copyfile(os.path.join(SRC, src), p(A, "wallpapers", "merlin", dst))
# domyślna tapeta: miękkie fale + logo, logo nad środkiem (ikony pulpitu po lewej)
logo_on("bg-soft.jpg", logo_height=0.30, y_center=0.40).save(
    p(A, "wallpapers", "merlin", "merlin-default.jpg"), quality=92)

# ---------------------------------------------------------------------------
# 3. ksplash (TDE) – silnik "Default": góra 400x248, paski ikon 400x64, dół 400x19
KS = os.path.join(ART, "opt", "trinity", "share", "apps", "ksplash", "Themes", "MerlinLinux")
top = cover(load("bg-soft.jpg").convert("RGB"), 400, 248).convert("RGBA")
_lg = fit(horizontal_logo(300), 360, 150)
top.alpha_composite(_lg, ((400 - _lg.width) // 2, (248 - _lg.height) // 2 - 6))
top.save(p(KS, "splash_top.png"))

bar_bg = vgradient(400, 64, (38, 82, 160), (24, 56, 122)).convert("RGBA")
ImageDraw.Draw(bar_bg).line((0, 0, 399, 0), fill=(110, 160, 230, 255))
icons = [fit(kbutton, 44, 44)]
for n in ("kcmprocessor", "hwinfo", "kcmx", "kcmkwm", "kfm_home"):
    icons.append(Image.open(os.path.join(SRC, "crystalsvg", n + ".png")).convert("RGBA"))
icons.append(fit(penguin, 46, 46))
active = bar_bg.copy()
inactive = bar_bg.copy()
slot = 400 / 7
for i, ic in enumerate(icons):
    x = int(slot * i + (slot - ic.width) / 2)
    y = (64 - ic.height) // 2
    active.alpha_composite(ic, (x, y))
    dim = ImageEnhance.Brightness(ImageEnhance.Color(ic).enhance(0.15)).enhance(0.75)
    dim.putalpha(ic.split()[3].point(lambda v: v * 45 // 100))
    inactive.alpha_composite(dim, (x, y))
active.save(p(KS, "splash_active_bar.png"))
inactive.save(p(KS, "splash_inactive_bar.png"))
bottom = vgradient(400, 19, (24, 56, 122), (14, 34, 80)).convert("RGBA")
bottom.save(p(KS, "splash_bottom.png"))
prev = Image.new("RGBA", (400, 248 + 64 + 19))
prev.paste(top, (0, 0)); prev.paste(active, (0, 248)); prev.paste(bottom, (0, 312))
prev.resize((300, 248)).save(p(KS, "Preview.png"))

# ---------------------------------------------------------------------------
# 4. Obrazek boczny KMenu (jak w Mandrake 9.x) – 26 px szerokości
KP = os.path.join(ART, "opt", "trinity", "share", "apps", "kicker", "pics")
SIDE_W, SIDE_H = 26, 340
side = vgradient(SIDE_W, SIDE_H, (44, 92, 176), (16, 40, 96)).convert("RGBA")
txt = Image.new("RGBA", (SIDE_H, SIDE_W), (0, 0, 0, 0))
f = font(F_SERIF_BI, 17)
d = ImageDraw.Draw(txt)
d.text((36, SIDE_W // 2 + 1), "Merlin Linux", font=f, fill=(255, 255, 255, 235), anchor="lm")
d.text((168, SIDE_W // 2 + 1), "Spirit", font=font(F_SANS, 10), fill=GOLD + (255,), anchor="lm")
side.alpha_composite(txt.rotate(90, expand=True))
star = fit(kbutton, 22, 22)
side.alpha_composite(star, ((SIDE_W - star.width) // 2, SIDE_H - star.height - 6))
side.save(p(KP, "merlin_kside.png"))
vgradient(SIDE_W, 4, (44, 92, 176), (44, 92, 176)).save(p(KP, "merlin_kside_tile.png"))

# ---------------------------------------------------------------------------
# 5. TDM – motyw ekranu logowania (1344x756 tło, panel 640x380)
TD = os.path.join(ART, "opt", "trinity", "share", "apps", "tdm", "themes", "merlin")
cover(load("wall-title-globes.jpg").convert("RGB"), 1920, 1080).save(p(TD, "background.png"))
panel = rounded_panel(640, 380, 18, fill=(240, 245, 252, 232), outline=(255, 255, 255, 255), outline_width=2)
band = vgradient(640, 64, (52, 104, 190), (28, 66, 140)).convert("RGBA")
hdr_band = Image.new("RGBA", (640, 380), (0, 0, 0, 0))
hdr_band.paste(band, (0, 0))
hm = Image.new("L", (640 * 4, 380 * 4), 0)
ImageDraw.Draw(hm).rounded_rectangle((8, 8, 637 * 4, 120 * 4), 16 * 4, fill=255)
ImageDraw.Draw(hm).rectangle((8, 64 * 4, 637 * 4, 120 * 4), fill=0)
hdr_band.putalpha(hm.resize((640, 380), Image.LANCZOS))
panel = Image.alpha_composite(panel, hdr_band)
mini = fit(horizontal_logo(120), 260, 46)
panel.alpha_composite(mini, (20, (64 - mini.height) // 2 + 1))
ImageDraw.Draw(panel).line((240, 84, 240, 350), fill=(160, 180, 210, 255), width=1)
panel.save(p(TD, "panel.png"))
for state, col in (("normal", (38, 84, 168)), ("over", (64, 120, 210)), ("pressed", (24, 58, 128))):
    b = glass_bar(110, 30, tuple(min(255, c + 40) for c in col), col, radius=8)
    t = ImageDraw.Draw(b)
    t.text((55, 15), "OK  ▶", font=font(F_SANS_B, 13), fill=WHITE, anchor="mm")
    b.save(p(TD, f"login_{state}.png"))
shot = cover(load("wall-title-globes.jpg").convert("RGBA"), 640, 360)
small_panel = panel.resize((320, 190), Image.LANCZOS)
shot.alpha_composite(small_panel, (282, 100))
shot.convert("RGB").save(p(TD, "screenshot.png"))

# ---------------------------------------------------------------------------
# 6. Plymouth – tło bez paska + elementy paska postępu
PL = os.path.join(ART, "usr", "share", "plymouth", "themes", "merlin")
pl_bg = logo_on("bg-soft.jpg", logo_height=0.30, y_center=0.40)
pl_bg.save(p(PL, "background.png"))
glass_bar(560, 34, (150, 190, 240), (70, 110, 180), alpha=110).save(p(PL, "progress-trough.png"))
glass_bar(552, 26, (150, 205, 255), (40, 110, 210)).save(p(PL, "progress-fill.png"))
glass_bar(320, 40, (238, 244, 255), (196, 214, 240), alpha=245, radius=10, gloss=False).save(p(PL, "entry.png"))
lk = Image.new("RGBA", (96, 96), (0, 0, 0, 0))
ld = ImageDraw.Draw(lk)
ld.rounded_rectangle((14, 42, 82, 90), 8, fill=(246, 200, 76, 255))
ld.arc((26, 8, 70, 60), start=180, end=360, fill=(246, 200, 76, 255), width=9)
ld.line((26, 34, 26, 44), fill=(246, 200, 76, 255), width=9)
ld.line((70, 34, 70, 44), fill=(246, 200, 76, 255), width=9)
lk.resize((32, 32), Image.LANCZOS).save(p(PL, "lock.png"))
bl = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
ImageDraw.Draw(bl).ellipse((4, 4, 44, 44), fill=(40, 70, 140, 255))
bl.resize((12, 12), Image.LANCZOS).save(p(PL, "bullet.png"))

# ---------------------------------------------------------------------------
# 7. GRUB – motyw (czcionki .pf2 generuje postinst przez grub-mkfont)
GR = os.path.join(ART, "usr", "share", "grub", "themes", "merlin")
cover(load("wall-title-globes.jpg").convert("RGB"), 1920, 1080).save(p(GR, "background.png"))


def nine_slice(prefix, w, h, radius, fill, outline=None):
    """Tnie zaokrąglony panel na 9 elementów styl_*.png dla GRUB."""
    img = rounded_panel(w, h, radius, fill=fill, outline=outline, outline_width=2)
    r = radius
    parts = {
        "nw": (0, 0, r, r), "n": (r, 0, w - r, r), "ne": (w - r, 0, w, r),
        "w": (0, r, r, h - r), "c": (r, r, w - r, h - r), "e": (w - r, r, w, h - r),
        "sw": (0, h - r, r, h), "s": (r, h - r, w - r, h), "se": (w - r, h - r, w, h),
    }
    for k, box in parts.items():
        img.crop(box).save(p(GR, f"{prefix}_{k}.png"))


nine_slice("menu", 120, 120, 16, fill=(10, 26, 66, 170), outline=(140, 180, 240, 200))
nine_slice("select", 80, 40, 10, fill=(255, 255, 255, 60), outline=(246, 200, 76, 255))
nine_slice("progress_bar", 40, 20, 8, fill=(10, 26, 66, 170), outline=(140, 180, 240, 200))
nine_slice("progress_highlight", 40, 20, 8, fill=(246, 200, 76, 230))

# ---------------------------------------------------------------------------
# 8. Calamares – branding
CB = os.path.join(CAL, "etc", "calamares", "branding", "merlin")
fit(penguin, 256, 256).save(p(CB, "logo.png"))
fit(kbutton, 128, 128).save(p(CB, "icon.png"))
fit(horizontal_logo(300), 760, 240).save(p(CB, "welcome.png"))
for i, src in enumerate(("bg-ribbons.jpg", "bg-space.jpg", "bg-circles.jpg", "bg-stars.jpg"), 1):
    cover(load(src).convert("RGB"), 960, 540).save(p(CB, f"slide{i}.jpg"), quality=88)

print("Zasoby wygenerowane w:", os.path.relpath(ART, ROOT), "i", os.path.relpath(CAL, ROOT))
