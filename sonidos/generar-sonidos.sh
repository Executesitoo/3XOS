#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-2.0-or-later
# 3XOS — genera los sonidos del sistema desde cero (tonos sintetizados).
# Requiere ffmpeg (o sox). En Arch: pacman -S ffmpeg
#
# Los sonidos son tonos limpios con envolvente suave, afinados en un
# acorde de La mayor: no se usa ningún archivo de terceros.
set -euo pipefail

AQUI="$(cd "$(dirname "$0")" && pwd)"
SALIDA="$AQUI/salidas"
mkdir -p "$SALIDA"

if command -v ffmpeg >/dev/null 2>&1; then
  MOTOR=ffmpeg
elif command -v sox >/dev/null 2>&1; then
  MOTOR=sox
else
  echo "Falta ffmpeg o sox. Instala uno: pacman -S ffmpeg" >&2
  exit 1
fi

# sintetiza <salida.wav> <frecuencia> <duración_s> <volumen 0-1> <tipo>
sintetizar() {
  local out="$1" f="$2" dur="$3" vol="$4" tipo="${5:-sine}"
  if [ "$MOTOR" = ffmpeg ]; then
    ffmpeg -hide_banner -loglevel error -y \
      -f lavfi -i "${tipo}=frequency=${f}:duration=${dur}" \
      -af "afade=t=in:st=0:d=0.01,afade=t=out:st=$(echo "$dur - 0.12" | bc -l):d=0.12,volume=${vol}" \
      -ar 48000 -ac 1 "$out"
  else
    sox -n -r 48000 -c 1 "$out" synth "$dur" "$tipo" "$f" \
      fade q 0.01 "$dur" "$(echo "$dur - 0.12" | bc -l)" vol "$vol"
  fi
}

echo "Generando sonidos en $SALIDA"

# 1. Notificación: dos notas ascendentes (La5 -> Mi6)
sintetizar "$SALIDA/_n1.wav" 880 0.22 0.28
sintetizar "$SALIDA/_tmp2.wav" 1318.5 0.34 0.24
# 2. Mensaje: tres notas cortas (Mi6, La6, Do7)
sintetizar "$SALIDA/_m1.wav" 1318.5 0.16 0.22
sintetizar "$SALIDA/_m2.wav" 1760 0.16 0.20
sintetizar "$SALIDA/_m3.wav" 2093 0.26 0.18
# 3. Error: dos notas graves descendentes
sintetizar "$SALIDA/_e1.wav" 392 0.18 0.26
sintetizar "$SALIDA/_e2.wav" 293.7 0.36 0.24
# 4. Inicio de sesión: acorde ascendente
sintetizar "$SALIDA/_i1.wav" 440 0.5 0.22
sintetizar "$SALIDA/_i2.wav" 554.4 0.5 0.20
sintetizar "$SALIDA/_i3.wav" 659.3 0.8 0.18
# 5. Cierre de sesión: acorde descendente
sintetizar "$SALIDA/_f1.wav" 659.3 0.5 0.20
sintetizar "$SALIDA/_f2.wav" 554.4 0.5 0.18
sintetizar "$SALIDA/_f3.wav" 440 0.9 0.20
# 6. Enchufar / desenchufar (muy cortos)
sintetizar "$SALIDA/_p1.wav" 1046.5 0.09 0.22
sintetizar "$SALIDA/_p2.wav" 784 0.10 0.20
# 7. Volumen / clic de UI
sintetizar "$SALIDA/_c1.wav" 1760 0.04 0.14

# Mezclas (notificación y mensaje ya son secuencias: se concatenan)
concatenar() { # salida entrada...
  local out="$1"; shift
  if [ "$MOTOR" = ffmpeg ]; then
    local lista
    lista="$(mktemp)"
    for f in "$@"; do echo "file '$f'" >> "$lista"; done
    ffmpeg -hide_banner -loglevel error -y -f concat -safe 0 -i "$lista" -ar 48000 -ac 1 "$out"
    rm -f "$lista"
  else
    sox "$@" "$out"
  fi
}

concatenar "$SALIDA/notificacion.wav" "$SALIDA/_n1.wav" "$SALIDA/_tmp2.wav"
concatenar "$SALIDA/mensaje.wav" "$SALIDA/_m1.wav" "$SALIDA/_m2.wav" "$SALIDA/_m3.wav"
concatenar "$SALIDA/error.wav" "$SALIDA/_e1.wav" "$SALIDA/_e2.wav"
concatenar "$SALIDA/inicio-sesion.wav" "$SALIDA/_i1.wav" "$SALIDA/_i2.wav" "$SALIDA/_i3.wav"
concatenar "$SALIDA/cierre-sesion.wav" "$SALIDA/_f1.wav" "$SALIDA/_f2.wav" "$SALIDA/_f3.wav"
concatenar "$SALIDA/conectar.wav" "$SALIDA/_p1.wav"
concatenar "$SALIDA/desconectar.wav" "$SALIDA/_p2.wav"
concatenar "$SALIDA/clic.wav" "$SALIDA/_c1.wav"

rm -f "$SALIDA"/_*.wav

# Convertir a OGG (formato que usa Plasma) y borrar los WAV intermedios
if command -v ffmpeg >/dev/null 2>&1; then
  for w in "$SALIDA"/*.wav; do
    ffmpeg -hide_banner -loglevel error -y -i "$w" -c:a libvorbis -q:a 6 "${w%.wav}.ogg"
    rm -f "$w"
  done
fi

ls -1 "$SALIDA"
echo "Sonidos generados."
