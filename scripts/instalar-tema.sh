#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
#
# 3XOS — instala el tema Liquid Glass, fondos, iconos, splash y la barra
# en un árbol airootfs (ISO) o en un sistema ya instalado (--sistema).
#
# Uso:
#   ./scripts/instalar-tema.sh --destino /ruta/airootfs     (ISO)
#   sudo ./scripts/instalar-tema.sh --sistema               (sistema vivo)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST=""
SISTEMA=0

while [[ $# -gt 0 ]]; do
  case "$1" in
    --destino) DEST="$2"; shift 2 ;;
    --sistema) SISTEMA=1; shift ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac
done

if [[ $SISTEMA -eq 1 ]]; then
  DEST="/"
elif [[ -z "$DEST" ]]; then
  echo "Falta --destino <airootfs> o --sistema" >&2; exit 2
fi

msg() { printf '\033[1;34m[3XOS:tema]\033[0m %s\n' "$*"; }

# Rutas
THEME_DIR="$DEST/usr/share/plasma/desktoptheme/3xos-liquid-glass"
LOOKFEEL_DIR="$DEST/usr/share/plasma/look-and-feel/org.3xos.liquidglass"
ICON_DIR="$DEST/usr/share/icons/3xos"
BG_DIR="$DEST/usr/share/backgrounds/3xos"
PLYMOUTH_DIR="$DEST/usr/share/plymouth/themes/3xos"
SPLASH_DIR="$LOOKFEEL_DIR/contents/splash"
LAYOUT_DIR="$DEST/usr/share/3xos"
SKEL="$DEST/etc/skel"

install -d "$THEME_DIR" "$LOOKFEEL_DIR" "$ICON_DIR" "$BG_DIR" "$PLYMOUTH_DIR" "$LAYOUT_DIR" \
           "$SKEL/.config"

# --- 1. Tema de escritorio Plasma (widgets) --------------------------------
msg "Tema de escritorio -> $THEME_DIR"
cp -a "$ROOT/tema/liquid-glass/." "$THEME_DIR/"
# Los esquemas de color van donde los busca Plasma (3XOS y 3XOSDark son los
# nombres que usan el Centro de control y el instalador)
for c in "$ROOT/tema/liquid-glass/colors/"*.colors; do
  [[ -e "$c" ]] || continue
  case "$(basename "$c")" in
    3xos-light.colors) install -Dm644 "$c" "$DEST/usr/share/color-schemes/3XOS.colors" ;;
    3xos-dark.colors)  install -Dm644 "$c" "$DEST/usr/share/color-schemes/3XOSDark.colors" ;;
  esac
done

# --- 2. Look-and-feel (tema global, splash, defaults) ----------------------
msg "Tema global y splash -> $LOOKFEEL_DIR"
cp -a "$ROOT/tema/look-and-feel/." "$LOOKFEEL_DIR/"
install -d "$SPLASH_DIR/images"
cp "$ROOT/recursos/logo-3xos.png" "$SPLASH_DIR/images/3xos.png"

# --- 3. Fondo de pantalla --------------------------------------------------
# El fondo por defecto es el de 3XOS-fondo-4K-nombre.png (3840x2160), que es
# el que eligió el usuario; el generado por script queda como alternativa.
msg "Fondos -> $BG_DIR"
F_NUEVO="$ROOT/fondos/fondo-3xos-nuevo.png"
F_NUEVO_OSC="$ROOT/fondos/fondo-3xos-nuevo-oscuro.png"
[[ -f "$F_NUEVO" ]] || F_NUEVO="$ROOT/fondos/fondo-3xos.png"
cp "$F_NUEVO" "$BG_DIR/fondo-3xos.png"                       # nombre que usa el tema
[[ -f "$F_NUEVO_OSC" ]] && cp "$F_NUEVO_OSC" "$BG_DIR/fondo-3xos-oscuro.png"
# Los dos fondos también como fondos "de sistema" (aparecen en Ajustes)
install -d "$DEST/usr/share/wallpapers/3xos/contents/images"
cp "$F_NUEVO" "$DEST/usr/share/wallpapers/3xos/contents/images/3840x2160.png"
cat > "$DEST/usr/share/wallpapers/3xos/metadata.json" <<'WALL'
{
    "KPlugin": {
        "Id": "3xos",
        "Name": "3XOS",
        "License": "GPL-2.0+",
        "Authors": [{ "Name": "3XOS" }]
    },
    "X-KDE-PluginInfo-Name": "3xos"
}
WALL
cp "$F_NUEVO" "$DEST/usr/share/wallpapers/3xos-fondo.png"

# --- 4. Iconos Aero (estilo Vista) ----------------------------------------
# Los alias (org.kde.dolphin, internet-web-browser…) llegan como PNG copiados
# porque Windows no deja crear enlaces sin permisos. Aquí, en Arch, se
# convierten en enlaces de verdad para no duplicar peso.
msg "Iconos Aero -> $ICON_DIR"
cp -a "$ROOT/iconos/." "$ICON_DIR/"
for tam in 16x16 22x22 24x24 32x32 48x48 64x64 128x128 256x256 512x512; do
  for base in "$ICON_DIR/$tam/apps"/3xos-*.png; do
    nombre=$(basename "$base" .png)
    case "$nombre" in
      3xos-dolphin) alias="org.kde.dolphin system-file-manager folder-documents" ;;
      3xos-konsole) alias="org.kde.konsole utilities-terminal" ;;
      3xos-kate)    alias="org.kde.kate accessories-text-editor" ;;
      3xos-systemsettings) alias="systemsettings preferences-system" ;;
      3xos-explor)  alias="internet-web-browser explor" ;;
      3xos-discover) alias="org.kde.discover plasmadiscover" ;;
      3xos-trash)   alias="user-trash user-trash-full" ;;
      3xos-imagenes) alias="folder-images" ;;
      3xos-calendario) alias="x-office-calendar" ;;
      3xos-correo)  alias="mail-message-new" ;;
      3xos-musica)  alias="multimedia-audio-player" ;;
      *) alias="" ;;
    esac
    for a in $alias; do
      ln -sf "$nombre.png" "$ICON_DIR/$tam/apps/$a.png"
    done
  done
done

# --- 5. Logo del sistema ---------------------------------------------------
cp "$ROOT/recursos/logo-3xos.png" "$DEST/usr/share/pixmaps/3xos.png"
install -d "$DEST/usr/share/icons/hicolor/256x256/apps"
cp "$ROOT/recursos/logo-3xos.png" "$DEST/usr/share/icons/hicolor/256x256/apps/3xos.png"
cat > "$DEST/etc/xdg/kcm-about-distrorc" <<'ABOUT'
[General]
Name=3XOS
LogoPath=/usr/share/pixmaps/3xos.png
Version=1.0 (Golden Gate)
Website=https://3xos.local
ABOUT

# --- 6. Scripts de escritorio (barra + dock) -------------------------------
msg "Layout del escritorio -> $LAYOUT_DIR"
install -m644 "$ROOT/escritorio/layout.js" "$LAYOUT_DIR/layout.js"
install -m755 "$ROOT/escritorio/aplicar-layout" "$LAYOUT_DIR/aplicar-layout"
install -m755 "$ROOT/escritorio/3xos-primer-arranque" "$LAYOUT_DIR/3xos-primer-arranque"
install -m755 "$ROOT/escritorio/cristal.sh" "$LAYOUT_DIR/cristal.sh"
# El tema global también necesita su propia copia del layout
install -d "$LOOKFEEL_DIR/contents"
install -m644 "$ROOT/escritorio/layout.js" "$LOOKFEEL_DIR/contents/layout.js"

# --- 7. Configuración por defecto de Plasma/KWin (skel) --------------------
msg "Configuración por defecto -> $SKEL/.config"
cp -a "$ROOT/escritorio/skel/." "$SKEL/"

# --- 8. Sonidos del sistema (fase 5; se copian si existen) -----------------
if [[ -d "$ROOT/sonidos" ]]; then
  install -d "$DEST/usr/share/sounds/3xos"
  cp -a "$ROOT/sonidos/." "$DEST/usr/share/sounds/3xos/"
fi

msg "Tema instalado."
