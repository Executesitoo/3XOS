#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# 3XOS · fase 2 — integración del tema Liquid Glass en un sistema ya
# instalado (no en la ISO). Para la ISO se usa build-iso.sh.
#
#   sudo ./scripts/instalar-en-sistema.sh            # tema + barra + dock
#   sudo ./scripts/instalar-en-sistema.sh --con-glass # además compila el
#                                                      efecto de refracción
#
# Lo que hace, en orden:
#   1. Copia tema, look-and-feel, fondos, iconos, splash y scripts a /usr.
#   2. Instala los valores por defecto en /etc/skel (afecta a usuarios nuevos).
#   3. Crea un paquete de efectos con el PKGBUILD de pkgs/kwin-effects-glass
#      (sólo con --con-glass; requiere base-devel).
#   4. Aplica el cristal y el layout en la sesión del usuario que ejecuta
#      sudo, no en la de root.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
CON_GLASS=0
for a in "$@"; do
  case "$a" in
    --con-glass) CON_GLASS=1 ;;
    *) echo "Opción desconocida: $a" >&2; exit 2 ;;
  esac
done

msg() { printf '\033[1;34m[3XOS:fase2]\033[0m %s\n' "$*"; }
die() { printf '\033[1;31m[3XOS:fase2:ERROR]\033[0m %s\n' "$*" >&2; exit 1; }

[[ $EUID -eq 0 ]] || die "Necesita root: sudo ./scripts/instalar-en-sistema.sh"
USUARIO="${SUDO_USER:-}"
[[ -n "$USUARIO" && "$USUARIO" != "root" ]] || die "Ejecútalo desde tu sesión con sudo (no como root directo)"

# --- 0. comprobaciones de versión -----------------------------------------
command -v plasmashell >/dev/null || die "No encuentro plasmashell: ¿está instalado Plasma 6?"
KWIN_VER="$(pacman -Q kwin 2>/dev/null | awk '{print $2}')"
[[ -n "$KWIN_VER" ]] || die "No encuentro el paquete kwin."
msg "KWin detectado: $KWIN_VER"
case "$KWIN_VER" in
  6.8*|6.7*|6.6*) : ;;
  *) msg "Aviso: el efecto Glass soporta 6.6, 6.7 y 6.8; con $KWIN_VER puede no compilar." ;;
esac

# --- 1. tema, escritorio, iconos, fondos ----------------------------------
msg "Instalando tema, fondos, iconos y scripts"
"$ROOT/scripts/instalar-tema.sh" --sistema

# Los scripts de escritorio van también a /usr/share/3xos
install -d /usr/share/3xos
install -m644 "$ROOT/escritorio/layout.js" /usr/share/3xos/layout.js
install -m755 "$ROOT/escritorio/aplicar-layout" /usr/share/3xos/aplicar-layout
install -m755 "$ROOT/escritorio/cristal.sh" /usr/share/3xos/cristal.sh
install -m755 "$ROOT/escritorio/3xos-primer-arranque" /usr/share/3xos/3xos-primer-arranque
install -d /usr/share/3xos/glass
install -m644 "$ROOT/recursos/glass-config.js" /usr/share/3xos/glass/glass-config.js

# --- 1b. plasmoids propios (fase 3) ---------------------------------------
msg "Instalando plasmoids: Centro de control, Dock y Buscador"
command -v kpackagetool6 >/dev/null || die "Falta kpackagetool6 (plasma-framework)."
for p in centro-control dock-3xos buscador-3xos; do
  # El id sale del metadata.json sin depender de python (la ISO no lo trae)
  id=$(grep -o '"Id"[[:space:]]*:[[:space:]]*"[^"]*"' "$ROOT/plasmoide/$p/metadata.json" \
        | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
  if [[ -d "/usr/share/plasma/plasmoids/$id" ]]; then
    kpackagetool6 --type Plasma/Applet --upgrade "$ROOT/plasmoide/$p" >/dev/null
  else
    kpackagetool6 --type Plasma/Applet --install "$ROOT/plasmoide/$p" >/dev/null
  fi
  msg "  $id"
done

# --- 1c. lanzador del buscador (kglobalaccel necesita un .desktop) --------
install -d /usr/share/applications
cat > /usr/share/applications/3xos-buscador.desktop <<'BUSCADOR'
[Desktop Entry]
Type=Application
Name=Buscador 3XOS
Name[es]=Buscador 3XOS
Comment=Buscar apps, archivos y ajustes (Meta+Espacio)
# KRunner ya está instalado con Plasma y es el mismo motor que usa el
# buscador. Se abre con --replace para que Meta+Espacio lo saque al frente.
Exec=krunner --replace
Icon=system-search
NoDisplay=true
X-KDE-GlobalAccel-CommandShortcut=true
X-KDE-StartupNotify=false
BUSCADOR

# --- 2. valores por defecto para usuarios nuevos --------------------------
msg "Valores por defecto en /etc/skel"
install -d /etc/skel/.config
cp -a "$ROOT/escritorio/skel/.config/." /etc/skel/.config/

# --- 3. efecto de refracción ----------------------------------------------
if [[ $CON_GLASS -eq 1 ]]; then
  command -v makepkg >/dev/null || die "Falta base-devel (makepkg) para compilar el efecto."
  msg "Compilando kwin-effects-glass en pkgs/kwin-effects-glass (10–20 min)"
  TMPBUILD="$(mktemp -d)"
  cp -a "$ROOT/pkgs/kwin-effects-glass/." "$TMPBUILD/"
  chown -R "$USUARIO" "$TMPBUILD"
  ( cd "$TMPBUILD" && sudo -u "$USUARIO" makepkg -f --noconfirm )
  PKG="$(ls "$TMPBUILD"/*.pkg.tar.zst 2>/dev/null | head -1)"
  [[ -n "$PKG" ]] || die "makepkg no generó ningún paquete. Revisa el log de arriba."
  msg "Instalando $(basename "$PKG")"
  pacman -U --noconfirm "$PKG"
  rm -rf "$TMPBUILD"
else
  msg "Sin --con-glass: se usará el blur nativo (sin refracción)."
fi

# --- 4. aplicar en la sesión del usuario -----------------------------------
msg "Aplicando cristal y layout en la sesión de $USUARIO"
sudo -u "$USUARIO" env PATH="$PATH" bash -lc '/usr/share/3xos/cristal.sh aplicar 45' || true
sudo -u "$USUARIO" env PATH="$PATH" bash -lc '/usr/share/3xos/aplicar-layout /usr/share/3xos/layout.js' || true

# Que el tema global quede seleccionado para este usuario desde ya
sudo -u "$USUARIO" kwriteconfig6 --file kdeglobals --group KDE --key LookAndFeelPackage org.3xos.liquidglass || true

# Atajo Meta+Espacio para el buscador
msg "Atajo Meta+Espacio -> Buscador 3XOS"
sudo -u "$USUARIO" kwriteconfig6 --file kglobalshortcutsrc \
  --group "3xos-buscador.desktop" --key "_launch" "Meta+Space,none,Buscador 3XOS" || true
sudo -u "$USUARIO" qdbus6 org.kde.kglobalaccel /kglobalaccel \
  org.kde.KGlobalAccel.reloadConfig 2>/dev/null || true

msg "Hecho. Cierra sesión y vuelve a entrar para ver el tema global completo."
msg "Diagnóstico:  /usr/share/3xos/cristal.sh estado"
