# kwin-effects-glass-3xos

Efecto de refracción de cristal para KWin 6.8 (Plasma 6.8 de Arch).
Es la pieza que convierte el desenfoque en *Liquid Glass*: el borde del
panel/ventana curva el fondo (refracción de Snell), rim light, esquinas.

- **Origen:** <https://github.com/4v3ngR/kwin-effects-glass> — v1.6.4, GPL-2.0-or-later.
- **Id del efecto:** `glass` (plugin en `/usr/lib/qt6/plugins/kwin/effects/plugins/glass.so`).
- **Grupo de configuración:** `[Effect-blurplus]` en `~/.config/kwinrc`.
- **Comprobado contra Arch (dic-2026):** kwin 6.8.4, kdecoration 6.8.4,
  qt6-base 6.12.1, extra-cmake-modules 6.33, KF6 6.33 (`kguiaddons`,
  `kconfigwidgets`, `kcmutils`, `kcrash`, `kconfigwidgets`…).
- El CMake del proyecto detecta solo KWin 6.7/6.8 (`GLASS_KWIN_67`,
  `GLASS_KWIN_68`): no hace falta pasar macros.

## Compilar e instalar

```bash
cd pkgs/kwin-effects-glass
makepkg -si            # pide base-devel, cmake, extra-cmake-modules
```

## Activar

```bash
# dentro de la sesión (no como root)
/usr/share/3xos/cristal.sh aplicar 45
/usr/share/3xos/cristal.sh estado
```

`cristal.sh` desactiva `blur` y activa `glass` (son excluyentes) y aplica los
valores de 3XOS. También se puede hacer a mano en **Ajustes → Efectos de
escritorio**: desactivar *Desenfoque* y activar *Glass*.

## Notas

- **Cada actualización de KWin puede exigir recompilar.** Si el cristal
  desaparece tras un `pacman -Syu`, vuelve a hacer `makepkg -si` y
  `cristal.sh aplicar`.
- El efecto **no** es compatible con el efecto *Translucency* de KWin ni con
  otros forks del blur: `cristal.sh` deja `blur` apagado por eso.
- En VirtualBox sin aceleración 3D este efecto no aporta nada útil: el
  primer arranque lo detecta y deja el modo ligero.
