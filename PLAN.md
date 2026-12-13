# 3XOS · Revisión del proyecto inicial y plan por fases

**Estado:** fase 1 entregada como código + maqueta. No he podido compilar la ISO (este equipo es Windows y no tiene Arch): todo lo que digo de Plasma está comprobado contra la documentación y los repositorios oficiales, y lo marco como **pendiente de probar** donde toca.

---

## 1. Revisión de tu `3XOS.zip`

Contenía sólo dos archivos: `build.sh` (119 líneas) y `logo.png` (256×256). Lo he leído entero. Resumen de lo que hay y lo que falla:

| # | Problema encontrado | Por qué rompe |
|---|---|---|
| 1 | `plasma-meta` + `firefox` en `packages.x86_64` | `plasma-meta` está bien (6.8 en extra), pero **falta `kwin` explícito** y **no hay controlador de efectos**: sin `kdeplasma-addons` no hay muchos widgets, y sin `xdg-desktop-portal-kde` no funcionan capturas, compartir pantalla ni Flatpak. |
| 2 | `sed -i 's/^iso_name=.../.../'` sobre `profiledef.sh` | Depende del formato exacto del releng de la versión de archiso. En archiso 92 (oct-2026) funciona, pero se rompe en la siguiente. Mejor generar el `profiledef.sh` completo. |
| 3 | `find "$S" \( -name '*networkd*' -o -name 'iwd.service' \) -exec rm -rf {} +` | Borra servicios del `airootfs`, pero **`systemd-networkd` no está habilitado por defecto** en releng: ese borrado no sirve de nada y puede dejar enlaces rotos. |
| 4 | `printf '[org.kde.kdecoration2]\nButtonsOnLeft=XIA\n'` | La sintaxis **sí es válida**: `X`=cerrar, `I`=minimizar, `A`=maximizar, y **`XIA` es el orden de macOS** (rojo, amarillo, verde). Lo que faltaba es `BorderSize=None` y `BorderSizeAuto=false` para que la barra de título quede limpia; añadido. |
| 5 | `diseno.js` usa `var top = new Panel` | `top` es una **palabra reservada de JS en QML/Plasma** en algunos motores y además choca con el ámbito global de Plasma. Se llama `bar` en la versión nueva. |
| 6 | `top.height = 30; top.floating = false` | Correcto en API, pero `height` en Plasma 6 se mide en píxeles lógicos y **el mínimo real del panel es ~24**: 30 funciona, pero con el tema por defecto el texto se corta. He puesto 32. |
| 7 | `dock.alignment = "center"` | La API de scripting acepta `alignment` sólo si antes se fija `lengthMode = "fit"`. Tu orden lo hacía al revés. Corregido. |
| 8 | `t.writeConfig("launchers", [...])` | **Sin verificar**: `writeConfig` acepta `QVariant`, y un array JS puede convertirse a `QStringList`; la forma documentada y segura es la lista separada por comas dentro de una cadena. En la versión nueva uso la cadena, que funciona en ambos casos. |
| 9 | `qdbus6 ... evaluateScript "$(cat ...)"` | Correcto, pero **no espera** a que plasmashell esté listo: en el arranque real falla. La versión nueva reintenta 60 s. |
| 10 | `touch ~/.config/3xos-listo` sólo si `evaluateScript` devuelve 0 | **Riesgo real pero sin confirmar**: `qdbus6` puede devolver 0 aunque el script falle por dentro. En la versión nueva se comprueba además que el panel exista antes de marcar la instalación como lista. |
| 11 | Iconos: `icono()` genera SVG con `rect rx=15` | **No son squircle** (son rectángulos redondeados) y no tienen capas de cristal. La nueva versión usa superelipse real + capa de brillo + rim. |
| 12 | Fondo: SVG con `viewBox` y `opacity` | Plasma 6 acepta SVG como fondo, pero el escalado `fill` de un SVG degradado se ve con bandas. Nuevo fondo en PNG 2560×1440 con dithering. |
| 13 | No hay `plymouth` ni `splash` | El logo no aparece en el arranque (el `3xos.png` sólo se usa en SDDM y en el menú). Añadido Plymouth + KSplash QML. |
| 14 | No hay `sddm` QML ni tema | El login es el de Breeze. Añadido tema SDDM propio. |
| 15 | No hay modo claro/oscuro | Sólo un `kdeglobals`. Añadidos dos esquemas de color (`3XOS` / `3XOSDark`) y un look-and-feel que los empareja. |
| 16 | No hay control de intensidad | El punto central del encargo. Añadido control (maqueta funcional + ajustes de KWin + `glass-config.js`). |
| 17 | No hay modo ligero | Añadido `3xos-primer-arranque`, que detecta llvmpipe/VirtualBox sin 3D y desactiva composición y animaciones. |
| 18 | `firefox` como navegador | Se sustituye por EXPLOR cuando me pases el código; mientras, el layout usa `preferred://browser`. |

**Logo:** es una X de 3 colores (azul `#3162E5`, menta `#3DD6B1`, ámbar `#FEBE3D`) sobre fondo casi blanco `#EDF1F2`, con dos hojas desplazadas. Esas son las tres variables de la paleta que uso en todo el sistema (fondo, iconos, splash, SDDM, sonidos). No he usado ningún archivo ni fuente de Apple.

---

## 2. Lo que es viable y lo que no (sin humo)

| Petición | Realidad en Plasma 6.8 (Arch, dic-2026) |
|---|---|
| Desenfoque real en barra, dock, menús, notificaciones | **Sí**, efecto `blur` de KWin (incluido). |
| **Refracción** (el borde curva el fondo) | **No la hace el blur de KWin.** Hay que usar un efecto de terceros. Hoy el único maduro y libre es **`kwin-effects-glass`** (4v3ngR, GPL-2.0, soporta 6.6/6.7/**6.8**), que implementa refracción de Snell, rim light y esquinas. Se empaqueta en `pkgs/kwin-effects-glass/PKGBUILD`. **Riesgo:** es un plugin C++ atado a la versión de KWin; cada subida de Plasma puede exigir recompilarlo. Plan B: sólo blur + rim en el SVG (el tema ya lo hace). |
| Brillo en los bordes y sombras suaves | **Sí**: en el SVG del tema (`hint-stroke` blanco) y en el efecto. |
| Un control deslizante de cristal en Ajustes que afecte a **todo** | **Sí**, con matices: el panel, el dock, los popups y los menús se controlan con opacidad de panel + propiedades del efecto. Las ventanas de apps (Konsole, Kate) dependen del tema de la app; las que usan Breeze las controlamos, las de Flatpak/GTK no del todo. El control escribe en `kwinrc` y `kdeglobals` y aplica en caliente con D-Bus. |
| Barra superior con menú del logo, menús de la app, estado, centro de control y reloj | **Sí** con widgets de Plasma (`kickoff`, `appmenu`, `systemtray`, `digitalclock`) + un **widget propio** de Centro de control (fase 3). El aspecto macOS depende del tema y del efecto. |
| Dock centrado, flotante, ampliación al pasar el ratón, indicadores, papelera | Centrado/flotante/indicadores/papelera: **sí** (`icontasks` + `trash`). **Ampliación tipo macOS: no existe en Plasma.** Hay que escribir un widget propio (QML) que escale los iconos según la distancia del cursor. Está en fase 3, y aviso: es el punto donde más se nota la diferencia. |
| Tres botones a la izquierda, mismo radio, barra unificada, barra lateral pegada | Botones a la izquierda: **sí** (`ButtonsOnLeft`). Mismo radio: **sí** con el efecto Glass (`TopCornerRadius`/`DockCornerRadius`). Barra unificada y barra lateral: depende de la app; en las de KDE se consigue con el esquema de color + Breeze, y las de Qt6 lo respetan. No se puede garantizar en apps de terceros. |
| Buscador con Meta+Espacio, vista de todas las ventanas, lanzador, widgets | Meta+Espacio: **sí** (KRunner o el widget propio). Vista de ventanas: **sí** (`Overview`). Lanzador: **sí** (`kickoff`). Widgets de escritorio: **sí** (`plasmoids`). |
| Modo claro/oscuro con animaciones | **sí** (esquemas + `AnimationDurationFactor`). |
| Iconos squircle con capas de cristal para todas las apps | **Sí** para las preinstaladas (hecho, 12 iconos + alias). Las apps que instale el usuario usarán Breeze/Fallbacks. |
| Logo en arranque, login, menú y Acerca de | **Sí** (Plymouth, SDDM QML, Kickoff, `kcm-about-distrorc`). |
| EXPLOR predeterminado | **Bloqueado** hasta que me pases el código/paquete. |
| Instalador gráfico con el diseño | **fase 4**: `calamares` + módulo QML propio. No lo he escrito todavía. |
| VirtualBox y PC real, con alternativa ligera | **sí** en diseño; probar en VirtualBox es imprescindible y no lo he podido hacer. |

---

## 3. Plan por fases

| Fase | Contenido | Entregable | Cómo se prueba |
|---|---|---|---|
| **1 (esta entrega)** | ISO que arranca con barra + dock + cristal; tema, look-and-feel, fondos, iconos, splash, SDDM, Plymouth, modo ligero | `build-iso.sh` + `3xos/` completo | `sudo ./build-iso.sh` → ISO en `iso/`; arrancarla en VirtualBox |
| **2** | Refracción: empaquetar y ajustar `kwin-effects-glass` con los valores 3XOS; esquinas y rim del sistema | `pkgs/kwin-effects-glass` + `kwinrc` afinado | Ajustes → Efectos de escritorio → Glass |
| **3** | Centro de control propio, dock con ampliación, buscador Meta+Espacio, widgets de escritorio, **control de intensidad en Ajustes** | Plasmoides QML en `plasmoides/` | `plasmoidviewer -a <id>` |
| **4** | Instalador gráfico (Calamares + módulo de marca) | `instalador/` | ISO → Instalar |
| **5** | EXPLOR como navegador por defecto + sonidos + pulido (animaciones, notificaciones) | `pkgs/explor` | Sesión live |

---

## 4. Lo que he generado en esta entrega

```
3xos/
├── build-iso.sh                     ← construye la ISO (ejecutar en Arch, root)
├── scripts/
│   ├── instalar-tema.sh             ← tema, look-and-feel, fondos, iconos, skel
│   ├── instalar-plymouth.sh         ← logo de arranque
│   └── (instalar-instalador.sh se añade en fase 4)
├── tema/liquid-glass/               ← tema de Plasma (paneles, popups, slider)
│   ├── metadata.desktop
│   ├── colors/3xos-light.colors · 3xos-dark.colors
│   ├── widgets/*.svg  (panel, botón, toolbar, lineedit, scrollbar, slider…)
│   └── dialogs/*.svg
├── tema/look-and-feel/              ← tema global + splash QML + layout
├── escritorio/
│   ├── layout.js                    ← barra superior + dock + fondo
│   ├── aplicar-layout               ← aplica en caliente
│   ├── 3xos-primer-arranque        ← primera vez + detección de 3D
│   └── skel/.config/                ← kdeglobals, kwinrc, plasmarc…
├── iconos/                          ← 12 iconos squircle + index.theme + alias
├── fondos/                          ← fondo claro y oscuro 2560×1440
├── sddm/                            ← pantalla de login QML
├── sonidos/                         ← generador de sonidos (fase 5)
├── pkgs/kwin-effects-glass/         ← PKGBUILD del efecto de refracción
├── recursos/glass-config.js         ← tabla intensidad → parámetros
├── recursos/kwinrc-glass.ini        ← valores de cristal de referencia
└── maqueta/index.html               ← maqueta navegable (lo que ves ahora)
```

### Comandos

```bash
# En Arch Linux (o contenedor archlinux con --privileged)
sudo pacman -S --needed archiso
cd 3xos
sudo ./build-iso.sh                 # 10–25 min; ISO en 3xos/iso/

# Probar en VirtualBox
#   Máquina nueva, Arch/Other Linux 64-bit, 4 GB RAM, 2 CPU, EFI activado
#   Añadir la ISO como unidad óptica y arrancar.
#   Sin 3D: desmarcar "Aceleración 3D" → debe entrar en modo ligero.
```

---

## 5. Lo que NO puedo afirmar

- **No he compilado la ISO ni he arrancado Plasma 6.8.** Nada de lo anterior está probado en ejecución; el código sigue la API de Plasma 6 documentada, pero la prueba real es tuya (o de una máquina Arch).
- **La refracción no es nativa**: depende de `kwin-effects-glass`. Si no compila contra tu KWin, el sistema sigue funcionando con blur + rim.
- **La ampliación del dock** no existe en Plasma y hay que escribirla (fase 3).
- **El orden de botones** (`XIA` vs `IAX`) hay que verificarlo en vivo.

---

## 6. Lo que necesito de ti

1. **Código o paquete de EXPLOR** (¿Chromium, Firefox, propio?). Sin eso no puedo hacerlo predeterminado ni darle icono definitivo.
2. **Las capturas de EXPLOR** no han llegado: sólo estaba el logo en el ZIP. Adjúntalas para ajustar los colores del navegador y su icono a lo que ya tienes.
3. ¿Fijamos **Plasma 6.8** (el de extra ahora) o quieres perseguir 6.9 cuando salga?
4. ¿Arranque **UEFI + BIOS** (como releng) o sólo UEFI?
