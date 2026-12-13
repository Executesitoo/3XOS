# 3XOS · Fase 3 — Centro de control, dock con ampliación y buscador

**Qué añade esta fase:** tres plasmoids propios que cubren lo que Plasma no
trae, más el arreglo de dos cosas que la fase 2 daba por buenas y no lo eran.

> Estado honesto: los tres plasmoids están escritos y sus archivos son
> válidos (JSON, XML y sintaxis), pero **no se han cargado en un Plasma real**:
> aquí sólo hay Windows. Los puntos que hay que mirar primero al probarlos
> están en la sección 5.

---

## 1. Lo que se ha verificado

| Cosa | Cómo | Resultado |
|---|---|---|
| API de scripting de paneles | `shell/scripting/panel.h` de plasma-workspace | Propiedades reales: `location, height, floating, lengthMode, alignment, offset, hiding, opacity, minimumLength, maximumLength` |
| Valores de `opacity` | `shell/panelview.h` | Sólo `adaptive`, `opaque`, `translucent` |
| Valores de `hiding` | `shell/scripting/panel.cpp` | `autohide`, `dodgewindows`, `windowsgobelow` |
| `addWidget` | `shell/scripting/containment.h` | `Q_INVOKABLE addWidget(...)`, devuelve un widget o nulo |
| Modelo de búsqueda | `applets/kicker/runnermodel.h` | `RunnerModel { query, runners, count }`, `modelForRow(i)`, y `trigger(row, actionId, argument)` en el modelo de resultados |
| Modelo de ventanas | `libtaskmanager` | `TasksModel` con `AppId` y `count` por ventana |
| KRunner en QML | árbol de `KDE/krunner` y `KRunner.qml` de Plasma | **No hay módulo público**: sólo `org.kde.krunner.private.view` (API privada). El buscador lo usa con esa reserva; el atajo Meta+Espacio lanza `krunner --replace`, que siempre funciona |
| Ids de los plasmoids | `metadata.json` | `org.3xos.controlcenter`, `org.3xos.dock`, `org.3xos.spotlight` |

**Dos correcciones a la fase 2** (las encontré al leer la API de scripting):

1. `panel.opacity = "custom"` **no existe**: `opacity` sólo acepta `adaptive`,
   `opaque` o `translucent`. Plasma lo ignoraba y dejaba el valor por defecto.
   Ahora se pone `adaptive` explícitamente (translúcido sobre el fondo, opaco
   con una ventana maximizada).
2. `panel.panelColor` **no existe** en la API. El color del panel lo pone el
   tema (`widgets/panel-background.svg`) y el efecto Glass. Se ha quitado, y
   `cristal.sh` guarda `X3osPanelColor` sólo como valor de referencia para la
   vista previa del Centro de control.

También se cambió `quitarPaneles()` por `quitarPanelesPropios()`: antes, aplicar
el layout **borraba todos los paneles del usuario**. Ahora sólo quita los dos
de 3XOS.

---

## 2. Centro de control (`plasmoide/centro-control/`)

Icono en la barra que abre un panel con:

- **Wi‑Fi** → `nmcli radio wifi on|off`
- **Bluetooth** → `bluetoothctl power on|off`
- **Modo** → `plasma-apply-colorscheme 3XOS` / `3XOSDark`
- **No molestar** → `plasmanotifyrc [Notifications] DoNotDisturb` + recarga
- **Intensidad de cristal** → `/usr/share/3xos/cristal.sh aplicar N`

El deslizador usa la misma tabla que el script y que la maqueta; debajo se ve
la traducción en números (refracción, borde, rim, desenfoque), así que se puede
comparar con lo que dice `cristal.sh estado`.

Todo se ejecuta por el `DataSource` de tipo `executable` de Plasma, que no
bloquea la interfaz.

## 3. Dock (`plasmoide/dock-3xos/`)

- **Ampliación**: el icono bajo el cursor crece a ×1.6; los vecinos a ×1.33 y
  ×1.13; el resto queda igual. Animación de 110 ms al pasar de un icono a otro.
- **Punto de app abierta** bajo el icono, leyendo `TasksModel`.
- Tamaño de icono, factor de ampliación y cuántos vecinos afecta: configurables
  en *Configurar dock 3XOS*.
- Sin fondo propio: el cristal lo pone el panel y el efecto Glass.

Si el plasmoid no está instalado, `layout.js` cae al gestor de tareas de Plasma
(`icontasks`), así que el dock nunca queda vacío.

## 4. Buscador (`plasmoide/buscador-3xos/`) y Meta+Espacio

- Campo de búsqueda con `ResultsModel` de `org.kde.krunner.private.view`:
  apps, archivos, ajustes, calculadora y unidades.
- Enter lanza el primer resultado, ↑/↓ para moverse, Esc para cerrar.
- Atajo **Meta+Espacio**: se escribe en `kglobalshortcutsrc` (grupo
  `3xos-buscador.desktop`) al instalar, y también va en `/etc/skel` de la ISO.
  Lanza `krunner --replace` (el KRunner de Plasma, que siempre está), no el
  plasmoid: así el atajo funciona aunque el módulo privado cambie de nombre en
  una versión futura.

---

## 5. Cómo probarlo

```bash
# 1) instalar los tres plasmoids en tu usuario
./scripts/instalar-plasmoids.sh

# 2) rehacer barra y dock (ya usan los plasmoids nuevos)
./escritorio/aplicar-layout ./escritorio/layout.js
```

O todo junto en un sistema Arch con Plasma:

```bash
sudo ./scripts/instalar-en-sistema.sh --con-glass
```

**Qué mirar, en este orden** (es donde más probable es que haya que ajustar):

1. Que la barra aparezca con el icono del Centro de control y el reloj con
   fecha, y que al pulsarlo salga el panel con el deslizador.
2. Que el deslizador mueva el cristal de verdad: al soltarlo debe cambiar el
   borde de la barra (si no, mira `/usr/share/3xos/cristal.sh estado`).
3. Que el dock muestre los seis iconos y que al pasar el ratón **sólo crezca
   el que está debajo** y sus vecinos, no toda la fila.
4. Que el punto aparezca bajo el icono al abrir esa app.
5. **Meta+Espacio** abre el buscador. Si no, en *Atajos* de Ajustes busca
   «Buscador 3XOS» y asígnalo a mano: el nombre del servicio es
   `3xos-buscador.desktop`.
6. En el buscador, escribir «term» y pulsar Enter debe abrir el terminal.

## 6. Riesgos de esta fase

1. **El dock puede no arrancar con `tasksModel`**: el import de
   `org.kde.taskmanager` en un plasmoid requiere que `libtaskmanager` esté
   disponible; si no, el dock no carga y el layout se queda sin dock. Por eso
   el fallback a `icontasks` está en `layout.js`, no en el QML.
2. **La ampliación puede hacer vibrar la fila** si el cursor queda justo en el
   borde de dos iconos. El redondeo por índice debería evitarlo, pero hay que
   verlo. Si pasa, se arregla con un margen de histéresis de 2 px.
3. **`bluetoothctl power` y `nmcli radio` necesitan polkit**; sin sesión
   gráfica activa fallan en silencio. La tarjeta cambia de estado aunque el
   comando falle: el siguiente refresco (5 s) lo corrige.
4. **El buscador puede mostrar resultados de runners que no interesan**
   (por ejemplo, pestañas de navegador). Se arregla en Ajustes → KRunner.
5. **Nada de esto está probado en Plasma real.** Es la fase con más superficie
   nueva, así que es la que más puede necesitar ajustes.
6. **El buscador depende de API privada de KRunner** (`org.kde.krunner.private.view`).
   Si en tu Plasma ese import no existe o cambió, el widget no carga; el atajo
   Meta+Espacio sigue abriendo KRunner. No es un fallo del sistema, es una
   limitación de lo que Plasma publica hoy.

---

## 7. Lo que queda para la fase 4

- Instalador gráfico (Calamares con la marca de 3XOS).
- Página de Ajustes de 3XOS con el deslizador de cristal dentro de Ajustes del
  sistema, en vez de sólo en el Centro de control.
- Widgets de escritorio propios (reloj grande, recordatorios).
- Modo oscuro completo con animación de transición.
