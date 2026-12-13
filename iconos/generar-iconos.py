#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-2.0-or-later
"""
3XOS — generador de iconos estilo «Windows Vista / Aero» (2007).

Uso:  python generar-iconos.py [--salida ../iconos] [--tam 256]

Qué tiene este estilo y no el anterior:
  * volumen de vidrio: cuerpo esmerilado + brillo especular curvado arriba,
    franja de luz, base oscurecida y sombra de contacto.
  * borde con doble rim (blanco arriba, azul oscuro abajo) y un halo exterior.
  * glifos grandes, con bisel, gradiente propio y sombra proyectada.
  * carpeta con dos lengüetas y papel asomando; documento con esquina doblada.
Todo dibujado aquí con PIL: nada de material de Microsoft ni de Apple.
"""
import math
import os
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageChops

# ---------------- paleta ----------------
AZUL = (49, 98, 229)
MENTA = (61, 214, 177)
AMBAR = (254, 190, 61)
BLANCO = (255, 255, 255)

SS = 4          # supersampling
TAM = 256       # tamaño base de trabajo
MARGEN = 0.09   # aire alrededor para el halo y la sombra


# ============================================================ formas
def _P(pts, k):
    return [c * k for p in pts for c in p]


def squircle(size, n=0.72, inset=0):
    """Máscara de superelipse: la silueta base de todos los iconos."""
    w = size
    m = Image.new("L", (w, w), 0)
    d = ImageDraw.Draw(m)
    cx = cy = w / 2
    r = w / 2 - inset
    pts = []
    steps = 720
    for i in range(steps):
        t = 2 * math.pi * i / steps
        ct, st = math.cos(t), math.sin(t)
        pts.append((cx + r * math.copysign(abs(ct) ** n, ct),
                    cy + r * math.copysign(abs(st) ** n, st)))
    d.polygon(pts, fill=255)
    return m


def degradado(size, c1, c2, angulo=90):
    """Degradado lineal en RGB. angulo=90 -> de arriba a abajo."""
    img = Image.new("RGB", (size, size))
    px = img.load()
    a = math.radians(angulo)
    dx, dy = math.cos(a), math.sin(a)
    vals = []
    for i in range(size):
        for _ in range(1):
            pass
    # precalcular por fila/columna
    for y in range(size):
        for x in range(size):
            t = ((x / (size - 1)) * dx + (y / (size - 1)) * dy)
            t = max(0.0, min(1.0, (t + abs(dx) * 0 + (dy if dy > 0 else 0)) / (abs(dx) + abs(dy) or 1)))
            px[x, y] = tuple(int(c1[i] + (c2[i] - c1[i]) * t) for i in range(3))
    return img


def degradado_rapido(size, c1, c2, vertical=True):
    """Degradado por líneas (mucho más rápido) para las bases."""
    img = Image.new("RGB", (size, size))
    d = ImageDraw.Draw(img)
    for i in range(size):
        t = i / max(1, size - 1)
        col = tuple(int(c1[j] + (c2[j] - c1[j]) * t) for j in range(3))
        if vertical:
            d.line([(0, i), (size, i)], fill=col)
        else:
            d.line([(i, 0), (i, size)], fill=col)
    return img


def con_alfa(img, mascara):
    """Convierte una imagen RGB + máscara en RGBA recortado."""
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out.paste(img.convert("RGBA"), (0, 0), mascara)
    return out


# ============================================================ piezas Aero
def brillo_especular(S, fuerza=1.0):
    """La cúpula de luz de Vista: elipse blanca en la mitad superior, con el
    borde inferior marcado (el «corte de agua» que hace el Aero)."""
    hi = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(hi)
    d.ellipse([-S * 0.08, -S * 0.58, S * 1.08, S * 0.50], fill=int(225 * fuerza))
    hi = hi.filter(ImageFilter.GaussianBlur(S * 0.02))
    # se apaga hacia la mitad inferior
    velo = Image.new("L", (S, S), 0)
    dv = ImageDraw.Draw(velo)
    dv.rectangle([0, S * 0.46, S, S], fill=0)
    dv.rectangle([0, 0, S, S * 0.46], fill=255)
    velo = velo.filter(ImageFilter.GaussianBlur(S * 0.09))
    return ImageChops.multiply(hi, velo)


def franja_de_luz(S):
    """Franja horizontal luminosa justo bajo el brillo (el «corte» de Aero)."""
    f = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(f)
    d.ellipse([S * 0.03, S * 0.42, S * 0.97, S * 0.56], fill=120)
    f = f.filter(ImageFilter.GaussianBlur(S * 0.012))
    corte = Image.new("L", (S, S), 0)
    dc = ImageDraw.Draw(corte)
    dc.rectangle([0, 0, S, S * 0.47], fill=255)
    corte = corte.filter(ImageFilter.GaussianBlur(S * 0.008))
    return ImageChops.multiply(f, corte)


def base_oscura(S, fuerza=110):
    """Peso visual en la parte baja del cuerpo (volumen de vidrio)."""
    b = Image.new("L", (S, S), 0)
    d = ImageDraw.Draw(b)
    d.ellipse([-S * 0.25, S * 0.46, S * 1.25, S * 1.70], fill=fuerza)
    return b.filter(ImageFilter.GaussianBlur(S * 0.07))


def rim_doble(S, forma, grosor=0.011):
    """Borde doble: luz blanca arriba, sombra azul abajo."""
    g = max(1, int(S * grosor))
    # anillo interior de la silueta
    er = forma.filter(ImageFilter.MinFilter(3))
    anillo = ImageChops.subtract(forma, er)
    anillo = anillo.filter(ImageFilter.GaussianBlur(S * 0.004))

    # mitad superior: blanco
    arriba = Image.new("L", (S, S), 0)
    da = ImageDraw.Draw(arriba)
    da.rectangle([0, 0, S, S * 0.55], fill=255)
    arriba = arriba.filter(ImageFilter.GaussianBlur(S * 0.03))

    # mitad inferior: azul muy oscuro
    abajo = Image.new("L", (S, S), 0)
    dab = ImageDraw.Draw(abajo)
    dab.rectangle([0, S * 0.45, S, S], fill=255)
    abajo = abajo.filter(ImageFilter.GaussianBlur(S * 0.03))

    luz = ImageChops.multiply(anillo, arriba)
    sombra = ImageChops.multiply(anillo, abajo)
    return luz, sombra


def halo_exterior(S, forma):
    """Aureola suave por fuera de la silueta (Aero siempre la tiene)."""
    fuera = ImageChops.invert(forma)
    crecido = forma.filter(ImageFilter.MaxFilter(3))
    aureola = ImageChops.multiply(fuera, crecido.filter(ImageFilter.GaussianBlur(S * 0.012)))
    return aureola


# ============================================================ cuerpo común
def cuerpo(S, c1, c2, cuerpo_a=255, brillo=1.0):
    """Vidrio Aero. c1 = color de arriba, c2 = color de abajo."""
    # c1 es el color de arriba; se oscurece un 12 % para dar volumen
    """El vidrio: degradado + brillo + franja + base + rims. Devuelve RGBA."""
    forma = squircle(S, 0.72, int(S * MARGEN))
    fondo = degradado_rapido(S, c1, c2, vertical=True)

    img = con_alfa(fondo, forma)

    # oscurecer la base
    osc = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    osc.putalpha(base_oscura(S))
    img.alpha_composite(osc)

    # brillo especular: sólo el 62 % de la cúpula, y con tope para que el
    # color de la base siga viéndose (en Vista el vidrio tapa poco)
    esp = brillo_especular(S, brillo).point(lambda v: int(v * 0.62))
    luz = Image.new("RGBA", (S, S), (255, 255, 255, 0))
    luz.putalpha(esp)
    img.alpha_composite(luz)

    # franja
    fr = Image.new("RGBA", (S, S), (255, 255, 255, 0))
    fr.putalpha(franja_de_luz(S))
    img.alpha_composite(fr)

    # rims
    arriba, abajo = rim_doble(S, forma)
    a1 = Image.new("RGBA", (S, S), (255, 255, 255, 0)); a1.putalpha(arriba)
    a2 = Image.new("RGBA", (S, S), (12, 24, 64, 0));     a2.putalpha(abajo)
    img.alpha_composite(a1)
    img.alpha_composite(a2)

    return img, forma


def sombra_contacto(S, forma):
    """Sombra difusa por debajo del icono."""
    s = Image.new("L", (S, S), 0)
    s.paste(forma.filter(ImageFilter.GaussianBlur(S * 0.035)), (0, int(S * 0.02)))
    s = s.point(lambda v: int(v * 0.45))
    sh = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    sh.putalpha(s)
    return sh


def glifo_con_volumen(dibujar, S, c1, c2, sombra=True):
    """Dibuja un glifo con bisel: relleno en degradado c1..c2, luz arriba y
    sombra proyectada. La máscara decide la forma; el color viene de c1/c2."""
    k = S / 256.0
    mascara = Image.new("L", (S, S), 0)
    dibujar(ImageDraw.Draw(mascara), S, 255)

    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))

    # 1. sombra proyectada
    if sombra:
        sh = Image.new("L", (S, S), 0)
        sh.paste(mascara, (int(1.6 * k), int(3 * k)))
        sh = sh.filter(ImageFilter.GaussianBlur(3.2 * k)).point(lambda v: int(v * 0.5))
        capa = Image.new("RGBA", (S, S), (10, 16, 34, 0))
        capa.putalpha(sh)
        out.alpha_composite(capa)

    # 2. relleno con degradado propio del glifo
    gr = degradado_rapido(S, c1, c2, vertical=True).convert("RGBA")
    relleno = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    relleno.paste(gr, (0, 0), mascara)
    out.alpha_composite(relleno)

    # 3. filo de luz en el borde superior del glifo
    borde = ImageChops.subtract(mascara, mascara.filter(ImageFilter.MinFilter(3)))
    arriba = Image.new("L", (S, S), 0)
    ImageDraw.Draw(arriba).rectangle([0, 0, S, int(S * 0.52)], fill=255)
    arriba = arriba.filter(ImageFilter.GaussianBlur(S * 0.015))
    halo = ImageChops.multiply(borde, arriba).point(lambda v: int(v * 0.75))
    hl = Image.new("RGBA", (S, S), (255, 255, 255, 0))
    hl.putalpha(halo)
    out.alpha_composite(hl)
    return out


# ============================================================ glifos
def _k(S):
    return S / 256.0


def g_carpeta(d, S, color):
    """Carpeta de Vista: lengüeta trasera, papel asomando, frente con volumen."""
    k = _k(S)
    # lengüeta trasera
    d.rounded_rectangle([46 * k, 70 * k, 140 * k, 118 * k], radius=10 * k, fill=color)
    # papel asomando
    d.rounded_rectangle([66 * k, 84 * k, 196 * k, 186 * k], radius=8 * k, fill=255)
    # frente de la carpeta (se dibuja encima)
    d.rounded_rectangle([44 * k, 104 * k, 212 * k, 200 * k], radius=14 * k, fill=color)


def g_carpeta_frente(d, S, color):
    """La parte delantera se pinta aparte para darle su propio degradado."""
    k = _k(S)
    d.rounded_rectangle([44 * k, 104 * k, 212 * k, 200 * k], radius=14 * k, fill=color)


def g_terminal(d, S, color):
    k = _k(S)
    d.rounded_rectangle([52 * k, 66 * k, 204 * k, 194 * k], radius=14 * k, fill=color)
    # barra de título
    d.rounded_rectangle([52 * k, 66 * k, 204 * k, 96 * k], radius=14 * k, fill=200)
    d.rectangle([52 * k, 86 * k, 204 * k, 96 * k], fill=170)


def g_terminal_signos(d, S, color):
    k = _k(S)
    d.line([80 * k, 122 * k, 104 * k, 142 * k, 80 * k, 162 * k], fill=color, width=int(11 * k), joint="curve")
    d.rounded_rectangle([118 * k, 152 * k, 166 * k, 166 * k], radius=5 * k, fill=color)


def g_lapiz(d, S, color):
    k = _k(S)
    d.polygon([[64 * k, 196 * k], [80 * k, 148 * k], [166 * k, 62 * k],
               [194 * k, 90 * k], [108 * k, 176 * k]], fill=color)
    d.polygon([[64 * k, 196 * k], [80 * k, 148 * k], [108 * k, 176 * k]], fill=250)


def g_ajustes(d, S, color):
    k = _k(S)
    cx = cy = 128 * k
    # corona dentada
    for i in range(8):
        a = math.pi * i / 4 + math.pi / 8
        x = cx + math.cos(a) * 62 * k
        y = cy + math.sin(a) * 62 * k
        d.rounded_rectangle([x - 20 * k, y - 20 * k, x + 20 * k, y + 20 * k], radius=7 * k, fill=color)
    d.ellipse([cx - 56 * k, cy - 56 * k, cx + 56 * k, cy + 56 * k], fill=color)


def g_ajustes_hueco(d, S, color):
    k = _k(S)
    cx = cy = 128 * k
    d.ellipse([cx - 24 * k, cy - 24 * k, cx + 24 * k, cy + 24 * k], fill=color)


def g_brújula(d, S, color):
    """Anillo (no disco): se pinta el círculo y luego se vacía el centro."""
    k = _k(S)
    cx = cy = 128 * k
    d.ellipse([cx - 68 * k, cy - 68 * k, cx + 68 * k, cy + 68 * k], fill=color)
    d.ellipse([cx - 56 * k, cy - 56 * k, cx + 56 * k, cy + 56 * k], fill=0)


def g_brújula_aguja(d, S, color):
    k = _k(S)
    cx = cy = 128 * k
    d.polygon([[cx, cy - 46 * k], [cx + 22 * k, cy + 4 * k], [cx - 22 * k, cy + 4 * k]], fill=color)
    d.polygon([[cx, cy + 46 * k], [cx + 22 * k, cy - 2 * k], [cx - 22 * k, cy - 2 * k]], fill=color)


def g_bolsa(d, S, color):
    k = _k(S)
    d.rounded_rectangle([54 * k, 108 * k, 202 * k, 196 * k], radius=16 * k, fill=color)
    d.arc([88 * k, 52 * k, 168 * k, 132 * k], start=185, end=355, fill=color, width=int(14 * k))


def g_papelera(d, S, color):
    k = _k(S)
    d.polygon([[70 * k, 96 * k], [186 * k, 96 * k], [174 * k, 196 * k], [82 * k, 196 * k]], fill=color)
    d.rounded_rectangle([58 * k, 78 * k, 198 * k, 98 * k], radius=8 * k, fill=color)
    d.rounded_rectangle([106 * k, 60 * k, 150 * k, 82 * k], radius=7 * k, fill=color)


def g_papelera_rayas(d, S, color):
    k = _k(S)
    for x in (98, 128, 158):
        d.line([x * k, 114 * k, x * k, 180 * k], fill=color, width=int(7 * k))


def g_documento(d, S, color):
    k = _k(S)
    d.polygon([[62 * k, 52 * k], [158 * k, 52 * k], [198 * k, 92 * k], [198 * k, 204 * k], [62 * k, 204 * k]],
              fill=color)


def g_documento_doblez(d, S, color):
    k = _k(S)
    d.polygon([[158 * k, 52 * k], [158 * k, 92 * k], [198 * k, 92 * k]], fill=color)


def g_imagen(d, S, color):
    k = _k(S)
    d.rounded_rectangle([54 * k, 76 * k, 202 * k, 180 * k], radius=14 * k, fill=color)


def g_imagen_interior(d, S, color):
    k = _k(S)
    d.ellipse([78 * k, 96 * k, 110 * k, 128 * k], fill=color)
    d.polygon([[62 * k, 172 * k], [116 * k, 120 * k], [152 * k, 160 * k],
               [172 * k, 142 * k], [194 * k, 172 * k]], fill=color)


def g_calendario(d, S, color):
    k = _k(S)
    d.rounded_rectangle([52 * k, 70 * k, 204 * k, 202 * k], radius=16 * k, fill=color)


def g_calendario_cabecera(d, S, color):
    k = _k(S)
    d.rounded_rectangle([52 * k, 70 * k, 204 * k, 108 * k], radius=16 * k, fill=color)
    d.rectangle([52 * k, 96 * k, 204 * k, 108 * k], fill=color)


def g_calendario_anillas(d, S, color):
    k = _k(S)
    d.rounded_rectangle([84 * k, 54 * k, 98 * k, 84 * k], radius=7 * k, fill=color)
    d.rounded_rectangle([158 * k, 54 * k, 172 * k, 84 * k], radius=7 * k, fill=color)


def g_correo(d, S, color):
    k = _k(S)
    d.rounded_rectangle([52 * k, 78 * k, 204 * k, 186 * k], radius=14 * k, fill=color)


def g_correo_pliegue(d, S, color):
    k = _k(S)
    d.line([62 * k, 88 * k, 128 * k, 136 * k, 194 * k, 88 * k], fill=color, width=int(10 * k), joint="curve")


def g_musica(d, S, color):
    k = _k(S)
    d.ellipse([62 * k, 148 * k, 108 * k, 186 * k], fill=color)
    d.ellipse([138 * k, 130 * k, 184 * k, 168 * k], fill=color)
    d.rounded_rectangle([98 * k, 74 * k, 110 * k, 168 * k], radius=5 * k, fill=color)
    d.rounded_rectangle([174 * k, 56 * k, 186 * k, 150 * k], radius=5 * k, fill=color)
    d.polygon([[98 * k, 74 * k], [186 * k, 56 * k], [186 * k, 82 * k], [98 * k, 100 * k]], fill=color)


# ============================================================ ensamblado
def icono(nombre, c1, c2, glifos, S=TAM, brillo=1.0, destino=None):
    """c1/c2: colores del cuerpo. glifos: lista de (dibujar, color1, color2)."""
    img, forma = cuerpo(S, c1, c2, brillo=brillo)

    for dibujar, (g1, g2) in glifos:
        capa = glifo_con_volumen(dibujar, S, g1, g2)
        img.alpha_composite(capa)

    # halo exterior
    h = Image.new("RGBA", (S, S), (255, 255, 255, 0))
    h.putalpha(halo_exterior(S, forma).point(lambda v: int(v * 0.30)))
    img.alpha_composite(h)

    # recorte final: el cuerpo se limita a la silueta (así el halo y el borde
    # no se salen) y la sombra de contacto queda por debajo, muy tenue
    recortado = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    recortado.paste(img, (0, 0), forma)
    out = Image.new("RGBA", (S, S), (0, 0, 0, 0))
    out.alpha_composite(sombra_contacto(S, forma))
    out.alpha_composite(recortado)

    if destino is not None:
        carpeta = os.path.join(destino, "%dx%d" % (S, S), "apps")
        os.makedirs(carpeta, exist_ok=True)
        out.save(os.path.join(carpeta, nombre + ".png"))
    return out


# Cada icono: (c1, c2, [(glifo, color1, color2), ...])
def recetas():
    """(color arriba, color abajo) del vidrio, y glifos con sus dos colores."""
    azul = ((150, 196, 255), (22, 62, 170))       # azul Vista
    acero = ((228, 234, 244), (104, 116, 140))    # gris plata
    ambar = ((255, 226, 140), (214, 116, 10))     # dorado
    verde = ((172, 244, 216), (16, 122, 108))     # menta 3XOS
    violeta = ((212, 184, 255), (84, 50, 178))
    rosa = ((255, 190, 220), (156, 40, 126))
    rojo = ((255, 176, 176), (176, 28, 46))
    noche = ((104, 120, 160), (18, 22, 40))

    blanco = ((255, 255, 255), (222, 230, 244))
    papel = ((255, 255, 255), (226, 234, 248))
    dorado = ((255, 232, 150), (218, 148, 18))
    metal = ((252, 253, 255), (146, 158, 182))
    menta = ((210, 255, 244), (36, 160, 140))
    azul_g = ((196, 224, 255), (60, 118, 224))
    turquesa = ((120, 210, 230), (20, 110, 160))
    grafito = ((88, 96, 122), (18, 22, 36))
    ambar_g = ((255, 220, 130), (222, 132, 16))
    rosa_g = ((255, 226, 240), (190, 70, 160))
    violeta_g = ((236, 220, 255), (126, 96, 226))
    gris_g = ((240, 244, 250), (120, 132, 156))
    rojo_g = ((255, 200, 200), (190, 40, 58))

    return {
        "3xos-dolphin": (azul, [
            (g_carpeta, dorado),
        ]),
        "3xos-konsole": (noche, [
            (g_terminal, grafito),
            (g_terminal_signos, ((170, 255, 226), (52, 208, 160))),
        ]),
        "3xos-kate": (ambar, [
            (g_lapiz, ambar_g),
        ]),
        "3xos-systemsettings": (acero, [
            (g_ajustes, metal),
            (g_ajustes_hueco, ((56, 66, 96), (22, 28, 46))),
        ]),
        "3xos-explor": (verde, [
            (g_brújula, ((255, 255, 255), (214, 238, 246))),
            (g_brújula_aguja, ((120, 210, 230), (20, 110, 160))),
        ]),
        "3xos-discover": (violeta, [
            (g_bolsa, violeta_g),
        ]),
        "3xos-trash": (acero, [
            (g_papelera, gris_g),
            (g_papelera_rayas, ((96, 108, 134), (56, 64, 88))),
        ]),
        "3xos-documento": (azul, [
            (g_documento, papel),
            (g_documento_doblez, ((178, 204, 244), (128, 166, 232))),
        ]),
        "3xos-imagenes": (verde, [
            (g_imagen, blanco),
            (g_imagen_interior, ((255, 210, 110), (36, 168, 142))),
        ]),
        "3xos-calendario": (rojo, [
            (g_calendario, ((255, 255, 255), (232, 238, 248))),
            (g_calendario_cabecera, ((255, 128, 138), (190, 34, 54))),
            (g_calendario_anillas, ((250, 250, 255), (176, 186, 206))),
        ]),
        "3xos-correo": (azul, [
            (g_correo, blanco),
            (g_correo_pliegue, azul_g),
        ]),
        "3xos-musica": (rosa, [
            (g_musica, rosa_g),
        ]),
    }


ALIAS = {
    # nombre que pide KDE / el escritorio -> icono 3XOS
    "org.kde.dolphin": "3xos-dolphin",
    "system-file-manager": "3xos-dolphin",
    "folder-documents": "3xos-dolphin",
    "org.kde.konsole": "3xos-konsole",
    "utilities-terminal": "3xos-konsole",
    "org.kde.kate": "3xos-kate",
    "accessories-text-editor": "3xos-kate",
    "systemsettings": "3xos-systemsettings",
    "preferences-system": "3xos-systemsettings",
    "internet-web-browser": "3xos-explor",
    "explor": "3xos-explor",
    "org.kde.discover": "3xos-discover",
    "plasmadiscover": "3xos-discover",
    "user-trash": "3xos-trash",
    "user-trash-full": "3xos-trash",
    "folder-images": "3xos-imagenes",
    "x-office-calendar": "3xos-calendario",
    "mail-message-new": "3xos-correo",
    "multimedia-audio-player": "3xos-musica",
}


def enlaces(salida):
    """Crea los alias como enlaces simbólicos a los iconos nuevos.

    En Windows los enlaces simbólicos necesitan permisos de administrador, así
    que si falla se copia el PNG (el resultado visual es el mismo). El script
    de instalación crea enlaces de verdad en Arch con `ln -s`.
    """
    for tam in ("256x256", "512x512"):
        carpeta = os.path.join(salida, tam, "apps")
        copias = 0
        for alias, destino in ALIAS.items():
            ruta = os.path.join(carpeta, alias + ".png")
            origen = os.path.join(carpeta, destino + ".png")
            if os.path.islink(ruta) or os.path.exists(ruta):
                os.remove(ruta)
            try:
                os.symlink(destino + ".png", ruta)
            except (OSError, NotImplementedError):
                import shutil
                shutil.copyfile(origen, ruta)
                copias += 1
        print("alias:", tam, len(ALIAS), "(copiados en vez de enlazados:", copias, ")")


def main():
    base = os.path.dirname(os.path.abspath(__file__))
    salida = os.path.join(base)
    tam = int(os.environ.get("TAM", "256"))

    for nombre, (fondo, glifos) in recetas().items():
        icono(nombre, fondo[0], fondo[1], glifos, tam, destino=salida)
        print("icono:", nombre)

    # La barra y los menús piden 16/22/24/32/48 px. Sin ellos Plasma reescala
    # desde 256 y se ve sucio.
    for chico in (16, 22, 24, 32, 48, 64, 128):
        carpeta = os.path.join(salida, "%dx%d" % (chico, chico), "apps")
        os.makedirs(carpeta, exist_ok=True)
        for nombre, (fondo, glifos) in recetas().items():
            icono(nombre, fondo[0], fondo[1], glifos, chico, destino=salida)
        print("tamaño:", chico)

    enlaces(salida)


if __name__ == "__main__":
    main()
