# 3XOS · Liquid Glass para Arch + Plasma 6

## Repositorio

- Código: https://github.com/Executesitoo/3XOS
- **Maqueta navegable** del escritorio: abre `maqueta/index.html` en el navegador
  (funciona sin instalar nada: ventanas, Explor, Kate, Archivos, Tienda, Ajustes).
- La **ISO** se publica en *Releases* (no cabe en el repositorio): ver `RELEASES.md`.
- Estado: la ISO **aún no se ha construido ni probado**; la maqueta sí funciona.

Sistema operativo basado en Arch Linux con el aspecto y el manejo de macOS
(Golden Gate) y cristal con refracción real. Todo el arte —logo, iconos,
fondos, sonidos, splash, login— es original y se genera desde este repositorio.

**Estado actual: fase 1** (ISO que arranca con barra superior, dock y cristal).
Ver [`PLAN.md`](PLAN.md) para la revisión del proyecto inicial, la viabilidad
de cada petición y el plan completo por fases.

## Lo que ya está hecho

- `build-iso.sh` — construye la ISO con archiso (Plasma 6.8 de Arch).
- `tema/liquid-glass` — tema de escritorio Plasma: paneles, popups, botones,
  barras de herramientas y diálogos con relleno translúcido + rim luminoso.
- `tema/look-and-feel` — tema global, splash de arranque QML y layout por defecto.
- `escritorio/layout.js` — barra superior (logo, menús de la app, bandeja,
  centro de control, reloj) y dock flotante centrado con indicadores y papelera.
- `escritorio/3xos-primer-arranque` — aplica el layout una vez y detecta si hay
  aceleración 3D; si no (VirtualBox sin 3D, llvmpipe) pasa a **modo ligero**.
- `iconos/` — 12 iconos **estilo Aero (Windows Vista)**: cuerpo de vidrio con
  cúpula especular, banda de luz, doble borde y glifos con bisel, dibujados de
  cero con `generar-iconos.py` (Pillow, supersampling ×4). Se generan en 16, 22,
  24, 32, 48, 64, 128, 256 y 512 px —cada tamaño se redibuja, no se escala— más
  alias para Dolphin, Konsole, Kate, Ajustes, Tienda, papelera, etc.
  Regenerar: `python iconos/generar-iconos.py`
- `fondos/` — fondos claro y oscuro 2560×1440 generados con `generar-fondos.py`.
- `sddm/` — pantalla de inicio de sesión QML con el logo y panel de cristal.
- `scripts/instalar-plymouth.sh` — logo 3XOS en el arranque.
- `pkgs/kwin-effects-glass` — PKGBUILD del efecto de refracción para KWin 6.8
  (el blur nativo no refracta; esto es lo que da el "Liquid Glass" de verdad).
- `maqueta/index.html` — maqueta navegable del escritorio (barra, dock con
  ampliación, ventana, buscador, control de intensidad). Sirve para validar
  el diseño antes de tocar Plasma.

## Construir la ISO

En Arch Linux, como root:

```bash
sudo pacman -S --needed archiso
sudo ./build-iso.sh
# ISO en ./iso/3xos-<fecha>-x86_64.iso
```

Probar en VirtualBox: máquina Arch/Other Linux 64-bit, 4 GB de RAM, 2 CPU,
EFI activado. Sin aceleración 3D entra en modo ligero automáticamente.

## Paleta de marca

| Color | Hex | Uso |
|---|---|---|
| Azul | `#3162E5` | acento, selección, iconos |
| Menta | `#3DD6B1` | foco, éxito, barra de progreso |
| Ámbar | `#FEBE3D` | avisos, detalles de marca |

## Lo que falta (fases 2–5)

Refracción afinada, centro de control y dock propios, control de intensidad
en Ajustes, instalador gráfico, EXPLOR como navegador por defecto y sonidos.
