#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""
3XOS — generador de fondos de pantalla (2560x1440).

Todo el arte es original: degradados, mallas de ruido y formas
geométricas dibujadas aquí. Paleta tomada del logo 3XOS.

Uso: python generar-fondos.py
"""
import math
import os
import random
from PIL import Image, ImageDraw, ImageFilter

W, H = 2560, 1440
AZUL = (49, 98, 229)
AZUL_PROF = (16, 22, 52)
MENTA = (61, 214, 177)
AMBAR = (254, 190, 61)
NOCHE = (8, 10, 20)


def degradado_vertical(c1, c2, w=W, h=H):
    img = Image.new("RGB", (w, h))
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / (h - 1)
        d.line([(0, y), (w, y)], fill=tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3)))
    return img


def mancha(size, color, radio, opacidad=120):
    """Disco radial difuso."""
    w = h = radio * 2
    img = Image.new("L", (w, h), 0)
    d = ImageDraw.Draw(img)
    for r in range(radio, 0, -2):
        a = int(opacidad * (1 - r / radio) ** 1.6)
        d.ellipse([radio - r, radio - r, radio + r, radio + r], fill=a)
    img = img.filter(ImageFilter.GaussianBlur(radio * 0.12))
    capa = Image.new("RGBA", (w, h), color + (0,))
    capa.putalpha(img)
    return capa


def fondo_claro():
    img = degradado_vertical((214, 228, 250), (255, 240, 222)).convert("RGBA")
    img.alpha_composite(mancha(0, (30, 74, 200), 1000, 150), (W // 2 - 1000, -560))
    img.alpha_composite(mancha(0, (24, 180, 150), 820, 140), (-420, H - 780))
    img.alpha_composite(mancha(0, (240, 160, 40), 760, 130), (W - 960, H - 660))
    return img


def fondo_oscuro():
    img = degradado_vertical(NOCHE, AZUL_PROF).convert("RGBA")
    img.alpha_composite(mancha(0, AZUL, 1000, 130), (W // 2 - 1000, -560))
    img.alpha_composite(mancha(0, MENTA, 820, 90), (-420, H - 760))
    img.alpha_composite(mancha(0, AMBAR, 720, 80), (W - 940, H - 640))
    return img


def malla_aurora(img, semilla=7):
    """Ondas suaves de color (estilo malla) sobre el fondo."""
    random.seed(semilla)
    capa = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(capa)
    colores = [AZUL + (70,), MENTA + (62,), AMBAR + (54,)]
    for i in range(7):
        col = colores[i % len(colores)]
        base_y = random.randint(int(H * 0.25), int(H * 0.85))
        amp = random.randint(60, 180)
        fase = random.uniform(0, math.tau)
        pts = []
        for x in range(0, W + 40, 40):
            y = base_y + amp * math.sin(x / random.choice([380, 520, 660]) + fase)
            pts.append((x, y))
        ancho = random.randint(90, 220)
        d.line(pts, fill=col, width=ancho, joint="curve")
    capa = capa.filter(ImageFilter.GaussianBlur(70))
    img.alpha_composite(capa)
    return img


def grano(img, intensidad=6):
    px = img.load()
    random.seed(3)
    for y in range(0, H, 2):
        for x in range(0, W, 2):
            r, g, b, a = px[x, y]
            n = random.randint(-intensidad, intensidad)
            px[x, y] = (max(0, min(255, r + n)), max(0, min(255, g + n)),
                        max(0, min(255, b + n)), a)
    return img


def marca(img, oscuro=False):
    """Marca de agua discreta: la X de 3XOS, muy tenue, abajo a la derecha."""
    d = ImageDraw.Draw(img)
    col = (255, 255, 255, 26) if not oscuro else (255, 255, 255, 22)
    cx, cy, s = W - 300, H - 260, 150
    d.line([cx - s, cy - s, cx + s, cy + s], fill=col, width=46)
    d.line([cx + s, cy - s, cx - s, cy + s], fill=col, width=46)
    return img


def main():
    aqui = os.path.dirname(os.path.abspath(__file__))
    salida = os.path.abspath(os.path.join(aqui, "..", "fondos"))
    os.makedirs(salida, exist_ok=True)

    claro = grano(marca(malla_aurora(fondo_claro())), 5)
    oscuro = grano(marca(malla_aurora(fondo_oscuro(), semilla=11), oscuro=True), 4)

    claro.convert("RGB").save(os.path.join(salida, "fondo-3xos.png"), optimize=True)
    oscuro.convert("RGB").save(os.path.join(salida, "fondo-3xos-oscuro.png"), optimize=True)
    print("fondos:", salida)


if __name__ == "__main__":
    main()
