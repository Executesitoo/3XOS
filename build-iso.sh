#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
#
# 3XOS — construcción de la ISO (fase 1)
# Ejecutar en Arch Linux (host o contenedor archlinux) con permisos de root:
#   sudo ./build-iso.sh
#
# Salida: ./iso/3xos-<fecha>-x86_64.iso
#
# Requisitos en el host: archiso >= 92, pacman, git (para el hook de
# paquetes locales si lo usas), y ~15 GB libres en /var/tmp.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
OUT="$ROOT/iso"
WORK="${3XOS_WORK:-/var/tmp/3xos-work}"
PROFILE="$ROOT/perfil-iso"

msg() { printf '\033[1;34m[3XOS]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[3XOS:ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Necesita root: sudo ./build-iso.sh"
command -v mkarchiso >/dev/null || die "Falta archiso. Instálalo con: pacman -S --needed archiso"

# --- 0b. Comprobar que los paquetes existen (rápido y evita fallar al final) -
#   sudo ./build-iso.sh --comprobar-paquetes
if [[ "${1:-}" == "--comprobar-paquetes" ]]; then
  faltan=0
  for p in $(sed -n "/^# --- Escritorio 3XOS ---/,/^PKGS$/p" "$0" \
             | grep -E '^[a-z0-9][a-z0-9._+-]*$'); do
    if ! pacman -Si "$p" >/dev/null 2>&1; then
      echo "NO EXISTE: $p"
      faltan=$((faltan+1))
    fi
  done
  echo "Paquetes que no están en los repos: $faltan"
  exit 0
fi

# --- 1. Perfil: partimos del releng de la versión de archiso instalada ------
msg "Preparando perfil en $PROFILE"
rm -rf "$PROFILE"
cp -a /usr/share/archiso/configs/releng "$PROFILE"

# --- 2. Metadatos de la ISO ------------------------------------------------
cat > "$PROFILE/profiledef.sh" <<'PROFILEDEF'
#!/usr/bin/env bash
# shellcheck disable=SC2034
iso_name="3xos"
iso_label="3XOS_$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="3XOS <https://3xos.local>"
iso_application="3XOS Live — Liquid Glass"
iso_version="$(date --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="arch"
buildmodes=('iso')
bootmodes=('bios.syslinux'
           'uefi.systemd-boot')
pacman_conf="pacman.conf"
airootfs_image_type="squashfs"
airootfs_image_tool_options=('-comp' 'zstd' '-Xcompression-level' '15' '-b' '1M')
bootstrap_tarball_compression=('zstd' '-c' '-T0' '--auto-threads=logical' '--long' '-19')
file_permissions=(
  ["/etc/shadow"]="0:0:400"
  ["/etc/gshadow"]="0:0:400"
  ["/root"]="0:0:750"
  ["/root/.automated_script.sh"]="0:0:755"
  ["/usr/local/bin/3xos-*"]="0:0:755"
)
PROFILEDEF

# --- 3. Paquetes -----------------------------------------------------------
# Nota: se usa plasma-meta (6.8 en extra) en vez de plasma-desktop suelto para
# traer kwin, plasmashell, sddm-kcm, kscreen, plasma-pa, plasma-nm, bluedevil
# y el resto del escritorio. kde-graphics-meta trae los efectos de KWin
# (incluido blur) y kdeplasma-addons trae los widgets que usa la barra.
cat >> "$PROFILE/packages.x86_64" <<'PKGS'

# --- Escritorio 3XOS ---
plasma-meta
plasma-wayland-protocols
kdeplasma-addons
sddm
plymouth
dolphin
konsole
kate
ark
gwenview
okular
spectacle
partitionmanager
discover
qt6-tools
qt6-wayland
qt6-multimedia
pipewire
pipewire-pulse
pipewire-jack
wireplumber
networkmanager
bluez
bluez-utils
xdg-desktop-portal-kde
xdg-user-dirs
noto-fonts
noto-fonts-emoji
ttf-liberation
inter-font
ttf-dejavu
# --- soporte de instalación / virtualización ---
virtualbox-guest-utils
virtualbox-guest-utils-nox
qemu-guest-agent
# Ajustes del sistema (apariencia, fondos, cristal) y terminal de la barra
plasma-systemmonitor
systemsettings
kde-gtk-config
kf6-servicemenus
# Red y sonido en la sesión live (NetworkManager ya viene, pero sin esto
# no hay icono ni notificaciones)
plasma-nm
plasma-pa
bluedevil
kscreen
powerdevil
# Herramientas que usan los scripts de 3XOS
mesa-utils
xorg-xrandr
wayland-utils
kdotool
# Fuentes y cursores del tema
ttf-roboto
breeze-gtk
oxygen-sounds
xorg-xwayland
mesa
vulkan-intel
vulkan-radeon
libva-intel-driver
libva-mesa-driver
efibootmgr
gptfdisk
dosfstools
btrfs-progs
xfsprogs
cryptsetup
# --- Instalador Calamares (fase 4) ---------------------------------------
# El binario lo trae scripts/instalar-instalador.sh (AUR); estas son sus
# dependencias de ejecución y las herramientas que usan sus módulos.
kpmcore
yaml-cpp
libpwquality
qt6-svg
qt6-declarative
polkit
sudo
grub
efibootmgr
PKGS

# --- 4. Ajustes propios dentro del airootfs --------------------------------
AI="$PROFILE/airootfs"

install -d "$AI"/etc/{sddm.conf.d,sysusers.d,tmpfiles.d,systemd/system/multi-user.target.wants,xdg/autostart}
install -d "$AI"/usr/share/{3xos,backgrounds/3xos,plasma/desktoptheme,plasma/look-and-feel,icons,pixmaps}
install -d "$AI"/usr/local/bin

# Nombre de máquina y bienvenida
echo 3xos > "$AI/etc/hostname"
cat > "$AI/etc/os-release" <<'OSR'
NAME="3XOS"
PRETTY_NAME="3XOS (Arch Linux)"
ID=3xos
ID_LIKE=arch
ANSI_COLOR="1;34"
HOME_URL="https://3xos.local"
LOGO=3xos
OSR

# --- 5. Tema, fondo, iconos, splash y barra (los aporta este repo) ---------
msg "Copiando tema Liquid Glass, fondos, iconos y widgets"
"$ROOT/scripts/instalar-tema.sh" --destino "$AI"

# --- 5b. Plasmoids propios (fase 3) ---------------------------------------
msg "Instalando plasmoids de 3XOS (Centro de control, Dock, Buscador)"
for p in centro-control dock-3xos buscador-3xos; do
  id=$(grep -o '"Id"[[:space:]]*:[[:space:]]*"[^"]*"' "$ROOT/plasmoide/$p/metadata.json" \
        | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
  install -d "$AI/usr/share/plasma/plasmoids/$id"
  cp -a "$ROOT/plasmoide/$p/." "$AI/usr/share/plasma/plasmoids/$id/"
done
# Atajo Meta+Espacio -> Buscador (kglobalshortcutsrc global del sistema)
install -d "$AI/etc/skel/.config"
cat > "$AI/etc/skel/.config/kglobalshortcutsrc" <<'ATAJO'
[3xos-buscador.desktop]
_launch=Meta+Space,none,Buscador 3XOS
ATAJO

# --- 6. Logo de arranque (Plymouth) y de inicio de sesión (SDDM) -----------
msg "Configurando Plymouth (logo 3XOS) y SDDM"
"$ROOT/scripts/instalar-plymouth.sh" --destino "$AI"
cat > "$AI/etc/sddm.conf.d/10-3xos.conf" <<'SDDM'
[Theme]
Current=3xos

[General]
Numlock=none

[Users]
MaximumUid=60000
MinimumUid=1000
SDDM
install -d "$AI/usr/share/sddm/themes/3xos"
cp "$ROOT/recursos/logo-3xos.png" "$AI/usr/share/sddm/themes/3xos/logo.png"
cp "$ROOT/sddm/theme.conf" "$AI/usr/share/sddm/themes/3xos/theme.conf"
cp "$ROOT/sddm/Main.qml" "$AI/usr/share/sddm/themes/3xos/Main.qml"

# --- 7. Autologin del live y servicio de primera configuración ------------
cat > "$AI/etc/sddm.conf.d/20-live-autologin.conf" <<'AUTOLOGIN'
[Autologin]
User=liveuser
Session=plasmawayland.desktop
Relogin=false
AUTOLOGIN

# Usuario live
echo 'u liveuser 1000 "3XOS" /home/liveuser /bin/bash' > "$AI/etc/sysusers.d/3xos.conf"
cat > "$AI/etc/tmpfiles.d/3xos.conf" <<'TMPF'
C /home/liveuser - - - - /etc/skel
Z /home/liveuser - liveuser liveuser
TMPF

# Servicios
# Servicios del invitado de VirtualBox: sin esto la VM va sin integración de
# ratón, pantalla redimensionable ni carpetas compartidas.
for srv in vboxservice.service; do
  ln -sf "/usr/lib/systemd/system/$srv" "$AI/etc/systemd/system/multi-user.target.wants/$srv"
done

ln -sf /usr/lib/systemd/system/sddm.service "$AI/etc/systemd/system/display-manager.service"
ln -sf /usr/lib/systemd/system/graphical.target "$AI/etc/systemd/system/default.target"
ln -sf /usr/lib/systemd/system/NetworkManager.service \
      "$AI/etc/systemd/system/multi-user.target.wants/NetworkManager.service"
ln -sf /usr/lib/systemd/system/bluetooth.service \
      "$AI/etc/systemd/system/multi-user.target.wants/bluetooth.service"

# Primera configuración del escritorio (barra + dock) al entrar en el live
cat > "$AI/etc/xdg/autostart/3xos-primer-arranque.desktop" <<'AUTOSTART'
[Desktop Entry]
Type=Application
Name=3XOS — configurar escritorio
Comment=Aplica la barra, el dock y el tema Liquid Glass la primera vez
Exec=/usr/share/3xos/3xos-primer-arranque
OnlyShowIn=KDE;
X-KDE-autostart-after=panel
X-KDE-autostart-phase=2
NoDisplay=true
AUTOSTART

# Enlace que el instalador copia al home del usuario nuevo: así el asistente
# de 3XOS corre en el primer arranque del sistema instalado.
cat > "$AI/usr/share/3xos/3xos-primer-arranque.desktop" <<'PRIMERA'
[Desktop Entry]
Type=Application
Name=3XOS — configurar escritorio
Comment=Aplica la barra, el dock y el tema Liquid Glass la primera vez
Exec=/usr/share/3xos/3xos-primer-arranque
OnlyShowIn=KDE;
X-KDE-autostart-after=panel
X-KDE-autostart-phase=2
NoDisplay=true
PRIMERA
chmod 644 "$AI/usr/share/3xos/3xos-primer-arranque.desktop"

# --- 8. Instalador gráfico (Calamares, con la marca de 3XOS) ---------------
# Calamares no está en los repos de Arch: el script lo compila desde AUR la
# primera vez (y lo cachea en .cache/). Con -1 se salta y se deja un aviso.
if [[ "${3XOS_SIN_INSTALADOR:-0}" == "1" ]]; then
  msg "AVISO: 3XOS_SIN_INSTALADOR=1, la ISO saldrá sin instalador gráfico"
else
  msg "Instalador gráfico: Calamares con la marca de 3XOS"
  "$ROOT/scripts/instalar-instalador.sh" --destino "$AI"
fi

# Plymouth también en el sistema instalable, no sólo en el live
install -d "$AI/etc/mkinitcpio.conf.d"
cat > "$AI/etc/mkinitcpio.conf.d/3xos-plymouth.conf" <<'MKINIT'
# 3XOS: tema de arranque propio
HOOKS=(base udev plymouth autodetect microcode modconf kms keyboard keymap consolefont block filesystems fsck)
MKINIT

# --- 9. Limpieza de la caché de pacman dentro del perfil -------------------
rm -f "$AI/etc/pacman.d/mirrorlist" 2>/dev/null || true

# --- 10. Construcción ------------------------------------------------------
msg "Construyendo la ISO (esto tarda entre 10 y 25 min)..."
mkdir -p "$OUT"
mkarchiso -v -w "$WORK" -o "$OUT" "$PROFILE"

msg "Hecho. ISO(s) en: $OUT"
ls -lh "$OUT"
