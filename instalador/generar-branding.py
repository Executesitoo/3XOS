#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""3XOS · genera las imágenes de la marca del instalador.

Entradas (las que ya tiene el proyecto, todas generadas desde cero):
    recursos/logo-3xos.png    logo de 3XOS
    fondos/fondo-3xos.png     fondo de escritorio (2560x1440)

Salidas en instalador/branding/3xos/:
    logo.png        512x512, fondo transparente
    icono.png       256x256, fondo transparente
    fondo.png       1920x1080, recortado del fondo de escritorio
    bienvenida.png  640x360, logo sobre un degradado de la paleta

Uso:  python generar-branding.py
"""
from pathlib import Path
import sys

try:
    from PIL import Image, ImageDraw, ImageFilter
except ImportError:
    sys.exit("Falta Pillow:  pip install pillow")

RAIZ = Path(__file__).resolve().parent.parent
LOGO = RAIZ / "recursos" / "logo-3xos.png"
FONDO = RAIZ / "fondos" / "fondo-3xos.png"
SALIDA = Path(__file__).resolve().parent / "branding" / "3xos"

AZUL = (49, 98, 229)
MENTA = (61, 214, 177)
CLARO = (237, 241, 242)
OSCURO = (14, 22, 38)


def quitar_fondo_claro(img, umbral=234):
    """Vuelve transparente el fondo claro de la paleta (237,241,242).

    Se hace por color, con un umbral BAJO a propósito: cae el fondo
    (237,241,242) y también los blancos del dibujo (250-255). No se pierde
    nada útil: esos blancos son un marco que queda dentro de lo que ya era
    fondo alrededor del dibujo, así que al quitarlos el logo se ve limpio
    sobre cualquier color.
    """
    img = img.convert("RGBA")
    datos = []
    for (r, g, b, a) in img.get_flattened_data():
        if r >= umbral and g >= umbral and b >= umbral:
            datos.append((r, g, b, 0))
        else:
            datos.append((r, g, b, a))
    limpia = Image.new("RGBA", img.size, (0, 0, 0, 0))
    limpia.putdata(datos)
    return limpia


def recortar_cuadrado(img):
    """Recorta al cuadrado central para que el logo no se deforme."""
    w, h = img.size
    lado = min(w, h)
    x = (w - lado) // 2
    y = (h - lado) // 2
    return img.crop((x, y, x + lado, y + lado))


def main():
    for p in (LOGO, FONDO):
        if not p.exists():
            sys.exit(f"No encuentro {p}")

    SALIDA.mkdir(parents=True, exist_ok=True)

    logo = Image.open(LOGO).convert("RGBA")
    # El logo tiene un borde de ~12 px del claro de la paleta (237,241,242).
    # Se recorta ese borde y el resto del claro se vuelve transparente.
    w, h = logo.size
    margen = int(min(w, h) * 0.05)      # ~12 px en el original de 256
    logo = logo.crop((margen, margen, w - margen, h - margen))
    logo = recortar_cuadrado(logo)

    # logo e icono. El fondo se quita DESPUÉS de escalar: al reducir, los
    # píxeles del borde se mezclan con el fondo y vuelven a quedar claros.
    marca = {}
    for nombre, lado in (("logo.png", 512), ("icono.png", 256)):
        marca[lado] = quitar_fondo_claro(
            logo.resize((lado, lado), Image.LANCZOS), umbral=234)
        marca[lado].save(SALIDA / nombre, optimize=True)
        print("  ", nombre)

    # fondo 16:9 recortado del fondo de escritorio
    fondo = Image.open(FONDO).convert("RGB")
    w, h = fondo.size
    objetivo = 16 / 9
    if w / h > objetivo:                     # demasiado ancho: recorta lados
        nw = int(h * objetivo)
        x = (w - nw) // 2
        fondo = fondo.crop((x, 0, x + nw, h))
    else:                                    # demasiado alto: recorta arriba/abajo
        nh = int(w / objetivo)
        y = (h - nh) // 2
        fondo = fondo.crop((0, y, w, y + nh))
    fondo = fondo.resize((1920, 1080), Image.LANCZOS)
    fondo.save(SALIDA / "fondo.png", optimize=True)
    print("   fondo.png")

    # bienvenida: degradado de la paleta + logo centrado, con halo suave
    bw, bh = 640, 360
    base = Image.new("RGB", (bw, bh), OSCURO)
    d = ImageDraw.Draw(base)
    for y in range(bh):                      # degradado vertical oscuro
        t = y / bh
        c = tuple(int(OSCURO[i] + (AZUL[i] * 0.35 - OSCURO[i]) * t) for i in range(3))
        d.line([(0, y), (bw, y)], fill=c)
    # halo menta detrás del logo
    halo = Image.new("RGBA", (bw, bh), (0, 0, 0, 0))
    dh = ImageDraw.Draw(halo)
    dh.ellipse([bw / 2 - 90, bh / 2 - 90, bw / 2 + 90, bh / 2 + 90], fill=MENTA + (70,))
    halo = halo.filter(ImageFilter.GaussianBlur(40))
    base = Image.alpha_composite(base.convert("RGBA"), halo)
    # logo (el ya limpio, sin fondo)
    lg = marca[512].resize((112, 112), Image.LANCZOS)
    base.alpha_composite(lg, (int(bw / 2 - 56), int(bh / 2 - 76)))
    base.convert("RGB").save(SALIDA / "bienvenida.png", optimize=True)
    print("   bienvenida.png")

    print("Branding generado en", SALIDA)


if __name__ == "__main__":
    main()
