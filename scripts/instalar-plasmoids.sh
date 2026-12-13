#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# 3XOS · instala los plasmoids propios (fase 3):
#   org.3xos.controlcenter  Centro de control (cristal, Wi-Fi, BT, modo, DND)
#   org.3xos.dock           Dock con ampliación
#   org.3xos.spotlight      Buscador Meta+Espacio
#
# Uso:  ./instalar-plasmoids.sh          (instala en el usuario actual)
#       sudo ./instalar-plasmoids.sh -s  (para todos: /usr/share/plasma/plasmoids)
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
DESTINO="$HOME/.local/share/plasma/plasmoids"

if [[ "${1:-}" == "-s" || "${1:-}" == "--sistema" ]]; then
    [[ $EUID -eq 0 ]] || { echo "Para -s hace falta sudo." >&2; exit 1; }
    DESTINO="/usr/share/plasma/plasmoids"
fi

command -v kpackagetool6 >/dev/null || {
    echo "Falta kpackagetool6 (paquete plasma-framework / kpackage)." >&2; exit 1
}

mkdir -p "$DESTINO"

for p in centro-control dock-3xos buscador-3xos; do
    origen="$ROOT/plasmoide/$p"
    # El id sale del metadata.json sin depender de python
    id=$(grep -o '"Id"[[:space:]]*:[[:space:]]*"[^"]*"' "$origen/metadata.json" \
          | head -1 | sed 's/.*"\([^"]*\)"$/\1/')
    destino="$DESTINO/$id"
    echo "== $id  ($p)"
    if [[ -d "$destino" ]]; then
        # Actualiza en el sitio (kpackagetool6 -u) conservando la configuración
        kpackagetool6 --type Plasma/Applet --upgrade "$origen" >/dev/null
    else
        kpackagetool6 --type Plasma/Applet --install "$origen" >/dev/null
    fi
    echo "   instalado en $destino"
done

# Atajo global Meta+Espacio para el buscador. Se escribe en la sesión del
# usuario que invoca el script (no en la de root).
if [[ $EUID -ne 0 && -n "${XDG_CURRENT_DESKTOP:-}" ]]; then
    echo "== atajo Meta+Espacio -> Buscador 3XOS"
    kwriteconfig6 --file kglobalshortcutsrc \
        --group "3xos-buscador.desktop" --key "_launch" "Meta+Space,none,Buscador 3XOS"
    qdbus6 org.kde.kglobalaccel /component/3xos-buscador \
        org.kde.kglobalaccel.Component.cleanUp 2>/dev/null || true
    qdbus6 org.kde.kglobalaccel /kglobalaccel org.kde.KGlobalAccel.reloadConfig 2>/dev/null || true
fi

echo
echo "Hecho. Para que la barra y el dock los usen:"
echo "   /usr/share/3xos/aplicar-layout"
echo "o, si no lo tienes instalado en /usr/share:"
echo "   $ROOT/escritorio/aplicar-layout $ROOT/escritorio/layout.js"
