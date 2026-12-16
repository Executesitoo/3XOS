#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# 3XOS · prepara el instalador Calamares dentro del airootfs del live
#
# Uso (desde build-iso.sh):
#   ./scripts/instalar-instalador.sh --destino "$AI"
#
# Qué hace:
#   1. Comprueba que están las imágenes de marca (las genera
#      instalador/generar-branding.py si faltan).
#   2. Compila Calamares desde AUR si no está ya en el sistema anfitrión
#      (Arch no lo tiene en los repos oficiales: sólo AUR).
#   3. Copia binario, bibliotecas QML, marca y módulos al airootfs.
#   4. Deja el lanzador en el escritorio del usuario live.
#
# Ojo: compilar Calamares tarda (Qt6). La primera vez son unos minutos.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
AI=""
CACHE="$ROOT/.cache"
set +u
if [ -n "$3XOS_CACHE" ]; then CACHE="$3XOS_CACHE"; fi
set -u
SIN_COMPILAR=0

msg()  { printf '\033[1;36m[3xos-instalador]\033[0m %s\n' "$*"; }
aviso(){ printf '\033[1;33m[3xos-instalador]\033[0m %s\n' "$*"; }
err()  { printf '\033[1;31m[3xos-instalador]\033[0m %s\n' "$*" >&2; }

while [ $# -gt 0 ]; do
    case "$1" in
        --destino)      AI="$2"; shift 2 ;;
        --destino=*)    AI="${1#*=}"; shift ;;
        --sin-compilar) SIN_COMPILAR=1; shift ;;
        -h|--help)      sed -n '2,20p' "$0"; exit 0 ;;
        *) err "Opción desconocida: $1"; exit 1 ;;
    esac
done

[ -n "$AI" ] || { err "Falta --destino (la raíz del airootfs)."; exit 1; }
[ -d "$AI" ] || { err "No existe el destino: $AI"; exit 1; }

ES_RAIZ=0
[ "$(id -u)" -eq 0 ] && ES_RAIZ=1

# ---------------------------------------------------------------- 1. marca ---
msg "Comprobando las imágenes de la marca"
FALTA=0
for img in logo.png icono.png fondo.png bienvenida.png; do
    [ -f "$ROOT/instalador/branding/3xos/$img" ] || FALTA=1
done
if [ "$FALTA" = 1 ]; then
    msg "Faltan imágenes: se generan con instalador/generar-branding.py"
    python "$ROOT/instalador/generar-branding.py" || {
        err "No se pudieron generar las imágenes (¿falta Pillow?)."
        err "Instala python-pillow y vuelve a intentarlo."
        exit 1
    }
fi

# ------------------------------------------------- 2. Calamares disponible ---
tiene_calamares() {
    command -v calamares >/dev/null 2>&1
}

if ! tiene_calamares; then
    if [ "$SIN_COMPILAR" = 1 ]; then
        err "Calamares no está instalado y se pidió --sin-compilar."
        exit 1
    fi
    msg "Calamares no está instalado: se compila desde AUR (esto tarda)"
    command -v makepkg >/dev/null 2>&1 || {
        err "No hay makepkg: este script tiene que correr en Arch con base-devel."
        exit 1
    }

    # Repositorio de AUR: se clona sólo el PKGBUILD, no el paquete entero
    AURDIR="$CACHE/calamares"
    mkdir -p "$CACHE"
    if [ ! -d "$AURDIR" ]; then
        # El paquete de AUR de Calamares 3.4 (Qt6). Si el usuario tiene otra
        # fuente, basta con dejar su PKGBUILD en $CACHE/calamares.
        if ! git clone --depth 1 https://aur.archlinux.org/calamares.git "$AURDIR"; then
            err "No se pudo clonar el paquete de AUR."
            err "Clónalo a mano y deja el PKGBUILD en $AURDIR:"
            err "    git clone https://aur.archlinux.org/calamares.git $AURDIR"
            exit 1
        fi
    fi

    ( cd "$AURDIR" && makepkg -s --noconfirm --needed ) || {
        err "makepkg falló al compilar Calamares (mira la salida de arriba)."
        exit 1
    }

    PKG=$(ls -1 "$AURDIR"/calamares-*.pkg.tar.zst 2>/dev/null | head -1 || true)
    [ -n "$PKG" ] || { err "No se generó el paquete .pkg.tar.zst"; exit 1; }

    msg "Instalando el paquete compilado en el sistema anfitrión"
    if [ "$ES_RAIZ" = 1 ]; then
        pacman -U --noconfirm --needed "$PKG"
    else
        sudo pacman -U --noconfirm --needed "$PKG"
    fi
fi

tiene_calamares || { err "Calamares sigue sin estar en el PATH."; exit 1; }

# --------------------------------------------------- 3. copia al airootfs ---
msg "Copiando Calamares y su configuración al live"

# Binario
install -Dm755 "$(command -v calamares)" "$AI/usr/bin/calamares"

# Bibliotecas QML propias de Calamares y sus módulos
for d in /usr/lib/calamares /usr/lib/qt6/qml/calamares /usr/lib/qt6/qml/QtQuick \
         /usr/lib/qt6/qml/QtQuick/Controls /usr/share/calamares; do
    [ -d "$d" ] || continue
    case "$d" in
        /usr/share/calamares) continue ;;   # lo sobrescribe el nuestro
        *) mkdir -p "$AI$d"; cp -a "$d/." "$AI$d/" ;;
    esac
done

# Nuestra configuración: lo que manda
rm -rf "$AI/usr/share/calamares"
mkdir -p "$AI/usr/share/calamares"
cp -a "$ROOT/instalador/settings.conf" "$AI/usr/share/calamares/"
cp -a "$ROOT/instalador/modules/." "$AI/usr/share/calamares/modules/"
cp -a "$ROOT/instalador/branding" "$AI/usr/share/calamares/branding/"

# Las imágenes de la marca ya están dentro de branding/3xos

# Lanzador del escritorio del live
install -Dm644 /dev/stdin "$AI/usr/share/applications/3xos-instalar.desktop" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Instalar 3XOS
Name[en]=Install 3XOS
Comment=Instala 3XOS en este equipo
Comment[en]=Install 3XOS on this computer
Exec=pkexec calamares
Icon=3xos-instalador
Terminal=false
Categories=System;
Keywords=install;instalar;3xos;
DESKTOP

# Icono del lanzador: el del instalador, con la marca de 3XOS
for T in 256 128 64 48 32; do
    mkdir -p "$AI/usr/share/icons/hicolor/${T}x${T}/apps"
done
if command -v convert >/dev/null 2>&1; then
    for T in 256 128 64 48 32; do
        convert "$ROOT/instalador/branding/3xos/icono.png" -resize "${T}x${T}" \
            "$AI/usr/share/icons/hicolor/${T}x${T}/apps/3xos-instalador.png"
    done
else
    # sin ImageMagick se usa el icono de 256 en todos los tamaños
    for T in 256 128 64 48 32; do
        cp "$ROOT/instalador/branding/3xos/icono.png" \
           "$AI/usr/share/icons/hicolor/${T}x${T}/apps/3xos-instalador.png"
    done
fi

# Arranque automático opcional en el live: NO se pone por defecto (una ISO de
# rescate no debe abrir un instalador a la fuerza). Se lanza desde el icono
# del escritorio o desde el menú.

# Un enlace en el escritorio del usuario live
mkdir -p "$AI/home/liveuser/Desktop"
cp "$AI/usr/share/applications/3xos-instalar.desktop" \
   "$AI/home/liveuser/Desktop/instalar-3xos.desktop"
chmod 755 "$AI/home/liveuser/Desktop/instalar-3xos.desktop"
if [ "$ES_RAIZ" = 1 ]; then
    chown 1000:1000 "$AI/home/liveuser/Desktop/instalar-3xos.desktop" 2>/dev/null || true
fi

msg "Listo: instalador de 3XOS en el live"
msg "  lánzalo con: pkexec calamares   (o el icono «Instalar 3XOS»)"
