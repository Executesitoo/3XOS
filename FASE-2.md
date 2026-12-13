# 3XOS · Fase 2 — refracción y ajustes finos del cristal

**Qué añade esta fase:** el cristal deja de ser sólo desenfoque y pasa a
*refractar* el fondo con un efecto de KWin propio, con un único perfil de
valores (intensidad 0–100) que se aplica a barra, dock, menús, diálogos y
esquinas. Todo lo nuevo está comprobado contra el código fuente del efecto y
los repositorios de Arch; **la ejecución real sobre Plasma sigue pendiente de
probar** (no tengo Arch aquí).

---

## 1. Lo que se ha verificado (y cómo)

| Cosa | Cómo lo he comprobado | Resultado |
|---|---|---|
| Que un efecto de KWin puede refractar | Código fuente del efecto | Sí: muestrean el backdrop y aplican shader (`RefractionStrength`, `RefractionEdgeSize`, `PhysicallyBasedRefraction`…) |
| Versión soportada | `CMakeLists.txt` del proyecto | ≥ 6.4, con `GLASS_KWIN_67` / `GLASS_KWIN_68` automáticas; rama soportada: **6.6, 6.7, 6.8** |
| Versión de KWin en Arch | `archlinux.org/packages` | **kwin 6.8.4-1** (extra, dic-2026); kdecoration 6.8.4; qt6-base 6.12.1; ECM 6.33; KF6 6.33 |
| Nombres de los paquetes KF6 | package search de Arch | Sin prefijo `kf6-`: `kguiaddons`, `kconfigwidgets`, `kcmutils`, `kcrash`, `kconfig`, `ki18n`, `kcoreaddons` |
| Nombres de las opciones | `src/blur.kcfg` (v1.6.4) | **31 de 31 opciones que escribe `cristal.sh` existen** (comprobado con un script que compara contra el `.kcfg`; la 32.ª, `X3osIntensity`, es propia y va documentada como tal) |
| Nombre del efecto y ruta | `src/CMakeLists.txt` + `metadata.json` | id **`glass`**, instala en `/usr/lib/qt6/plugins/kwin/effects/plugins/`, config en `[...]/configs/` |
| D-Bus | README + `src/kcm` | `org.kde.KWin /Effects` → `loadEffect`, `reconfigureEffect` |
| Grupo de configuración | `blur.kcfg` | `[Effect-blurplus]` en `kwinrc` |

Fuentes: `github.com/4v3ngR/kwin-effects-glass` (v1.6.4) y `archlinux.org/packages`.

---

## 2. Archivos de la fase 2

```
escritorio/cristal.sh            ← nuevo · perfil único de cristal
pkgs/kwin-effects-glass/
├── PKGBUILD                     ← reescrito · deps reales de Arch, sin macros manuales
└── README.md                    ← nuevo · cómo compilar, activar y diagnosticar
scripts/instalar-en-sistema.sh   ← nuevo · tema + cristal en un sistema ya instalado
escritorio/layout.js             ← paneles con opacity="custom" + color del tema
escritorio/3xos-primer-arranque  ← delega en cristal.sh (un solo sitio de verdad)
escritorio/skel/.config/kwinrc   ← valores de referencia actualizados
```

---

## 3. El perfil de cristal (`cristal.sh`)

Un solo mando, 0–100, igual que el control deslizante que pediste:

| Intensidad | Desenfoque (px) | Refracción | Borde refractado | Rim (px) | Saturación | Tinte |
|---|---|---|---|---|---|---|
| 0 (muy claro) | 8 | 0.85 | 26 | 24 | 1.55 | `#060a0e1a` |
| 45 (por defecto) | 11 | 0.60 | 22 | 17 | 1.39 | `#180a0e1a` |
| 100 (casi opaco) | 16 | 0.30 | 16 | 10 | 1.20 | `#2e0a0e1a` |

Además fija esquinas (ventana 14 px, menús 14 px, dock 24 px), activa el rim
especular en las esquinas superior derecha e inferior izquierda (luz del
cristal), y escribe el color de relleno de los paneles en
`kwinrc [General] X3osPanelColor` como valor de referencia (lo lee el Centro
de control para la vista previa). Ojo: la API de scripting de Plasma no tiene
`panelColor` ni `opacity="custom"`; el color del panel lo pone el tema
(`widgets/panel-background.svg`) y el efecto Glass. Esto se corrigió al
escribir la fase 3.

```bash
/usr/share/3xos/cristal.sh aplicar 45   # aplica en caliente
/usr/share/3xos/cristal.sh estado       # qué está activo y con qué valores
/usr/share/3xos/cristal.sh desactivar   # vuelve al blur nativo
```

Si el efecto no está instalado, `aplicar` **no rompe nada**: avisa y deja el
blur nativo de KWin activo con los paneles a `opacity="custom"` (mismo aspecto
que la maqueta). Modo de reserva, sin cristal roto.

---

## 4. Cómo probarlo

### A. En la ISO (recomendado)

```bash
cd 3xos
sudo pacman -S --needed archiso base-devel
sudo ./build-iso.sh
```

Y dentro de la sesión live:

```bash
cristal.sh           # no: usa la ruta completa
/usr/share/3xos/cristal.sh estado
/usr/share/3xos/cristal.sh aplicar 20   # cristal muy claro
/usr/share/3xos/cristal.sh aplicar 80   # casi opaco
```

Comprueba en este orden:
1. La barra superior y el dock refractan el fondo al moverlos por encima de
   una ventana (arrastra una ventana bajo la barra).
2. Los menús de Kickoff y el menú contextual del escritorio tienen borde
   luminoso y esquinas de 14 px.
3. El dock tiene esquinas de 24 px.
4. `cristal.sh aplicar 100` → casi opaco; `aplicar 0` → muy transparente.

### B. En un sistema Arch con Plasma 6.8 ya instalado

```bash
git clone/descomprime 3xos
sudo 3xos/scripts/instalar-en-sistema.sh --con-glass
```

Compila el efecto con `makepkg`, lo instala, copia tema/iconos/fondos,
aplica el cristal y reescribe la barra y el dock en tu sesión.

### C. Sin el efecto (sólo para ver el resto)

```bash
sudo 3xos/scripts/instalar-en-sistema.sh     # sin --con-glass
```

---

## 5. Riesgos reales de esta fase

1. **KWin es un blanco móvil.** El efecto es un módulo C++ enlazado a KWin.
   Una subida de Plasma puede dejarlo inservible hasta recompilar. Mitigación:
   el modo de reserva (blur nativo) y `cristal.sh estado` para diagnosticar.
   No puedo garantizar que compile con Plasma 6.9.
2. **Glass y Blur son excluyentes** y también chocan con el efecto
   *Translucency*. `cristal.sh` deja `blur` apagado y no toca *Translucency*;
   si el usuario lo activa, el cristal se atenúa (lo advierte el propio
   proyecto).
3. **Coste en GPU.** En VirtualBox con 3D emulado o en GPU integrada antigua
   el efecto puede dar tirones. El primer arranque ya detecta llvmpipe y pasa
   a modo ligero (sin composición). En un PC real con GPU normal es fluido.
4. **No he podido compilar ni ver el efecto en marcha.** Las claves y las
   rutas son las del código fuente, pero el aspecto final (cuánta refracción
   es "la justa") hay que afinarlo viéndolo: los valores de la tabla son un
   punto de partida medido en la maqueta, no un resultado probado.

---

## 6. Lo que queda para la fase 3

El mando de intensidad hoy se usa desde consola (`cristal.sh`) y desde el
Centro de control de la maqueta. En la fase 3 se convierte en:

- un **plasmoid de Centro de control** (slider + Wi-Fi/BT/ modos) que escribe
  la misma clave `X3osIntensity`,
- la **página de Ajustes de 3XOS** con el mismo deslizante y vista previa,
- el **dock con ampliación** y el **buscador Meta+Espacio**.
