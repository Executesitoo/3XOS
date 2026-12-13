#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# 3XOS — instala el tema Plymouth "3xos" (logo de arranque) en un airootfs
# o en el sistema. El tema se genera aquí mismo para no depender de archivos
# binarios que no podamos revisar.
#
# Uso: ./scripts/instalar-plymouth.sh --destino /ruta/airootfs
#      sudo ./scripts/instalar-plymouth.sh --sistema
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DEST=""; SISTEMA=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --destino) DEST="$2"; shift 2 ;;
    --sistema) SISTEMA=1; shift ;;
    *) echo "Opción desconocida: $1" >&2; exit 2 ;;
  esac
done
if [[ $SISTEMA -eq 1 ]]; then DEST="/"; fi
[[ -n "$DEST" ]] || { echo "Falta --destino o --sistema" >&2; exit 2; }

msg() { printf '\033[1;34m[3XOS:plymouth]\033[0m %s\n' "$*"; }
P="$DEST/usr/share/plymouth/themes/3xos"
install -d "$P" "$DEST/etc/plymouth"

msg "Generando tema Plymouth en $P"
cp "$ROOT/recursos/logo-3xos.png" "$P/logo.png"

cat > "$P/3xos.plymouth" <<'PLY'
[Plymouth Theme]
Name=3XOS
Description=Arranque de 3XOS con logo y barra de cristal
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/3xos
ScriptFile=/usr/share/plymouth/themes/3xos/3xos.script
PLY

cat > "$P/3xos.script" <<'SCRIPT'
# 3XOS · tema Plymouth (script)
# Fondo sólido oscuro, logo centrado y barra de progreso fina menta.

Window.SetBackgroundTopColor(0.039, 0.055, 0.102);
Window.SetBackgroundBottomColor(0.039, 0.055, 0.102);

logo_image = Image("logo.png");
logo_sprite = Sprite(logo_image);
logo_sprite.SetX(Window.GetWidth() / 2 - logo_image.GetWidth() / 2);
logo_sprite.SetY(Window.GetHeight() / 2 - logo_image.GetHeight() / 2 - 40);

title_image = Image.Text("3XOS", 0.94, 0.96, 1.0);
title_sprite = Sprite(title_image);
title_sprite.SetX(Window.GetWidth() / 2 - title_image.GetWidth() / 2);
title_sprite.SetY(Window.GetHeight() / 2 + logo_image.GetHeight() / 2 - 20);

# Barra de progreso: dos rectángulos (riel + relleno)
bar_w = 220;
bar_h = 4;
bar_x = Window.GetWidth() / 2 - bar_w / 2;
bar_y = Window.GetHeight() - 120;

track_image = Image.Text("", 1, 1, 1);
track_pixel = Image(1, 1);
track_pixel.Fill(1, 1, 1, 0.18);
track_sprite = Sprite(track_pixel);
track_sprite.SetX(bar_x);
track_sprite.SetY(bar_y);
track_sprite.SetWidth(bar_w);
track_sprite.SetHeight(bar_h);

fill_pixel = Image(1, 1);
fill_pixel.Fill(0.239, 0.839, 0.694, 1.0);
fill_sprite = Sprite(fill_pixel);
fill_sprite.SetX(bar_x);
fill_sprite.SetY(bar_y);
fill_sprite.SetHeight(bar_h);
fill_sprite.SetWidth(1);

progress = 0.0;
fun refresh_callback () {
    progress = Plymouth.GetProgress();
    if (progress < 0) progress = 0.05;
    if (progress > 1) progress = 1;
    fill_sprite.SetWidth(bar_w * progress);
    if (Plymouth.GetMode() == "shutdown") {
        logo_sprite.SetOpacity(1.0 - progress);
    }
    return 1;
}
Plymouth.SetRefreshFunction(refresh_callback);
SCRIPT

cat > "$DEST/etc/plymouth/plymouthd.conf" <<'CONF'
[Daemon]
Theme=3xos
ShowDelay=0
DeviceTimeout=8
CONF

# El hook de mkinitcpio para plymouth lo pone el paquete plymouth de Arch;
# aquí sólo nos aseguramos de que el tema quede registrado.
if [ -d "$DEST/etc" ]; then
  msg "Tema instalado. Recuerda añadir 'plymouth' a HOOKS en /etc/mkinitcpio.conf"
  msg "y ejecutar: mkinitcpio -P"
fi
