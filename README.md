# Waygate

Waygate es un addon para **World of Warcraft Retail** que reúne accesos a teletransportes en una **pestaña integrada en el mapa del mundo**, organizados por **continente y zona de destino**.

## Funcionalidades

- Navegación geográfica: continente → zona.
- Búsqueda por nombre de destino o teletransporte.
- Continentes plegables con las cabeceras nativas de Misiones y dos columnas de teletransportes por continente; los nombres largos se abrevian con puntos suspensivos.
- Favoritos, filtro de favoritos y revisión manual accesibles desde el engranaje, sin ocupar espacio en la cabecera.
- Una única entrada «Piedra de hogar» que agrupa las animaciones desbloqueadas y elige una variante al usarla, sin repetir la anterior si hay varias disponibles.
- Descubrimiento automático de habilidades aprendidas, objetos en bolsas, objetos equipados y juguetes desbloqueados.
- Sección Hogares: casas de ambas facciones detectadas desde el listado de Blizzard, acceso seguro con clic izquierdo, favoritos, reutilización compartida y regreso a la ubicación anterior cuando el juego lo permite. Aprende las coordenadas de la parcela desde el mapa del vecindario al visitarlo, las comparte entre personajes y descarta datos obsoletos al cambiar de casa. La previsualización respeta los ajustes de aprendizaje e icono del mapa.
- Detección dinámica de nuevos hechizos de teletransporte a partir del libro de hechizos y de efectos de uso de objetos.
- Actualización automática al cambiar equipamiento, recibir objetos, aprender hechizos, desbloquear juguetes y después de combate.
- Iconos, tooltips y reutilizaciones.
- Accesos a teletransportes de clase, raciales y profesiones, juguetes de ingeniería, anillos y capas, y portales de mazmorras aprendidos.
- Pestaña propia dentro del panel lateral del mapa del mundo, junto a Misiones, Eventos y Leyenda, con icono dorado de fondo transparente cuando está inactiva y portal original, también transparente, a todo color al seleccionarla.
- Cambio entre **Waygate** y **Misiones** desde el lateral del mapa, conservando el mapa visible.
- Preferencias persistentes.

## Instalación

1. Descarga el código desde GitHub y coloca la carpeta del addon con el nombre `Waygate` dentro de `World of Warcraft/_retail_/Interface/AddOns/`.
2. Reinicia el juego o recarga la interfaz y actívalo desde la lista de addons.
3. Abre el mapa del mundo y pulsa la pestaña **Waygate**.

## Personalizar teletransportes y piedras de hogar

En el menú contextual de un destino (clic derecho, o Mayús + clic derecho si activaste la navegación directa) puedes elegir **Ocultar teletransporte**. En el engranaje, **Teletransportes ignorados (restaurar)** permite recuperarlos, incluso si ya no los posee el personaje activo. Se conservan los favoritos y las coordenadas aprendidas.

En **Apariencias de piedra de hogar**, disponible desde el engranaje y el menú contextual de la piedra de hogar agrupada, marca únicamente las variantes que quieras usar. La selección aleatoria utiliza solo las variantes habilitadas; si desactivas todas, desaparece la fila hasta que habilites alguna. Los ajustes se guardan por identificador y se comparten entre personajes. No modifican la colección de Blizzard.

## Teletransportes ausentes

Waygate recuerda por personaje los objetos de teletransporte detectados en bolsas y equipo. Si desaparecen, conserva su fila en gris sin acción de uso; los favoritos y la previsualización siguen disponibles. En el engranaje, **Seguimiento de teletransportes** permite desactivar el historial, ocultar los ausentes, desactivar Syndicator o mostrar objetos de otros personajes (desactivado por defecto). El menú contextual permite olvidar objetos de ubicación desconocida. Los objetos que vuelvan a las bolsas se detectan automáticamente.

Si Syndicator está instalado, se consulta su API pública para los identificadores registrados o recordados. Se indican banco personal, banco de banda guerrera, correo u otro personaje según sus últimos datos; no se garantiza la ubicación actual ni la posibilidad de transferir el objeto. Sin Syndicator no se distingue el banco de una venta o eliminación. Los objetos de piedra de hogar agrupados siguen limitados a variantes utilizables. No se escanea el banco ni se duplica su contenido.

## Organización del catálogo

La pestaña prioriza los favoritos en una sección propia (sin duplicarlos), después los destinos de la expansión actual y los continentes clásicos según la facción del personaje: Kalimdor primero para la Horda y Reinos del Este primero para la Alianza, seguidos de Rasganorte. Las demás regiones se ordenan principalmente de las expansiones más recientes a las más antiguas; los destinos sin clasificar quedan al final. El orden usa identificadores de mapa, no los nombres traducidos. Los mapas de expansiones futuras deberán incorporarse a la tabla de clasificación.

En el engranaje de ajustes, **Orden de secciones** permite elegir Inteligente (predeterminado), Alfabético (favoritos primero) o Personalizado. En **Reordenar secciones**, selecciona una sección y pulsa Subir o Bajar para cambiar su posición, incluso la de Favoritos. El cambio activa el modo personalizado y se guarda en WaygateDB, compartido entre personajes. Las secciones no disponibles en el personaje conservan sus posiciones guardadas; las nuevas aparecen al final. Puedes cambiar de modo sin perder el orden personalizado o usar Restaurar orden predeterminado para borrarlo.

Los destinos se clasifican según los datos de mapa del juego, utilizando `C_Map`, `UiMapID` y los nombres localizados del cliente. El objetivo es que el usuario encuentre cada destino según el lugar al que llega.

Waygate reconstruye automáticamente el catálogo del personaje mediante `Discovery.lua`. Recorre los hechizos aprendidos, los objetos presentes en las bolsas y ranuras equipadas y los juguetes conocidos. El archivo `Data.lua` contiene **metadatos de destinos para identificadores conocidos**, no una lista de entradas que se muestren automáticamente: un teletransporte solo aparece cuando el personaje lo ha aprendido o lo tiene disponible. El escaneo también acepta nombres de habilidades o efectos de objeto claramente relacionados con teletransporte aunque no exista una entrada en la base de datos. Estos destinos sin mapeo se agrupan como «Destino sin clasificar». Para ampliar el catálogo geográfico, se añaden identificadores y sus `UiMapID` a `Data.lua`.

Los hechizos obtenidos mediante reputaciones y logros se detectan cuando se aprenden; los juguetes al desbloquearse; los objetos cuando aparecen en bolsas o equipo. No se afirma que todas las habilidades del juego puedan identificarse únicamente por su nombre: **las APIs de WoW no etiquetan universalmente los teletransportes**, por lo que la base de destinos debe seguir ampliándose y corrigiéndose.

## Variantes de piedra de hogar

Las piedras de hogar y los juguetes que comparten el destino del hogar se agrupan en una sola entrada «Piedra de hogar». El sistema solo incluye variantes que posee el personaje. Al pulsar la entrada fuera de combate, Waygate selecciona aleatoriamente una variante, evitando usar dos veces seguidas la misma cuando existen alternativas. En combate se respeta la selección preparada anteriormente, porque WoW prohíbe reconfigurar atributos protegidos. «Recuerdo astral» y otros transportes con destinos o mecánicas distintas permanecen independientes. Los favoritos existentes de variantes individuales se migran al favorito común.

## Panel integrado en el mapa

Abre el mapa del mundo y pulsa la pestaña **Waygate**, junto a **Misiones, Eventos y Leyenda** en la barra lateral derecha. Al seleccionar cualquiera de las pestañas de Blizzard, su contenido aparece automáticamente y Waygate deja de mostrarse. El panel Waygate utiliza el marco, el fondo y la barra de scroll del registro de misiones. Solo los continentes utilizan las cabeceras desplegables nativas, que ocupan todo el ancho. Los teletransportes se distribuyen en dos columnas y muestran la zona arriba y, si se conoce, la ciudad, mazmorra o lugar específico debajo; los nombres completos abreviados se conservan en el tooltip. El clic izquierdo utiliza el teletransporte y el clic derecho abre un menú para marcar o quitar favoritos y mostrar el destino en el mapa. Opcionalmente, activa «Abrir el mapa del destino con clic derecho» en el engranaje para abrir la zona sin pasar por el menú; Mayús + clic derecho conserva el menú y los destinos sin ubicación fija también lo mantienen. «Mostrar icono de destino en el mapa» permite ocultar el marcador de Waygate sin desactivar la navegación. La reutilización se muestra únicamente sobre el icono. Los destinos variables o desconocidos conservan el nombre del objeto o hechizo. La cabecera mantiene únicamente el buscador y la flecha de retorno cuando se previsualiza un destino. El filtro **Favoritos** y **Actualizar** están en el engranaje; la precisión de las coordenadas se consulta en el tooltip del marcador o de la flecha. Los nombres de las mazmorras se obtienen del cliente mediante sus identificadores cuando están disponibles. Waygate solo se abre desde su pestaña del mapa. No dispone de ventana flotante ni comandos de chat.

La integración utiliza las pestañas y el sistema de selección de paneles de Blizzard; no crea botones adicionales de navegación ni altera manualmente el tamaño del mapa. El cambio de pestaña se restringe fuera de combate para respetar las acciones protegidas de WoW.

## Estado del desarrollo

**Versión: 0.8.1 — cabecera compacta y nombres de mazmorras (beta).**

- La detección es dinámica, pero la clasificación geográfica de todos los teletransportes aún no está completa. Los efectos de uso con nombres no reconocibles necesitarán un ID en la base de datos.
- La compatibilidad con todas las variantes de cliente y las restricciones de combate deben probarse dentro del juego.
- Las acciones de juguetes usan el tipo seguro `toy`. Los objetos equipables que estén en las bolsas pueden requerir equiparse antes de utilizarlos, según el comportamiento protegido de Blizzard. Al pulsar un destino equipable que está en las bolsas, Waygate guarda la ranura original y equipa el objeto. Muestra su reutilización real sobre el icono y un borde verde cuando está listo para el segundo clic. Al terminar el lanzamiento, intenta restaurar automáticamente el equipo original, espera a que termine la carga del mundo y comprueba la restauración antes de mostrar un aviso; si el juego lo impide, conserva la operación pendiente para recuperarla. Los objetos que ya estaban equipados no se sustituyen ni requieren un clic adicional.
- Los juguetes descubiertos por inspección de la colección pueden depender de los filtros activos en la caja de juguetes. Los IDs conocidos se comprueban directamente, sin depender de esos filtros; los juguetes descubiertos durante la sesión se conservan mientras sigan perteneciendo al personaje/cuenta. La detección incluye hechizos aprendidos dentro de desplegables del libro y efectos de uso con descripciones reconocibles.
- Los destinos variables, como la piedra de hogar y los generadores de agujeros de gusano, se muestran en una sección especial o bajo el continente correspondiente, sin inventar una zona fija.

## Estructura

```text
Waygate/
├── Waygate.toc
├── Core.lua
├── Data.lua
├── Discovery.lua # descubrimiento del personaje
├── MapPanel.lua # pestaña dentro del mapa
├── Art/       # recursos visuales utilizados por la interfaz
└── Assets/    # originales gráficos y exportaciones
```

## Desarrollo local y publicación

Los scripts siguen el flujo de los otros addons del proyecto y se ejecutan desde cualquier directorio.

```bash
# Instalación local en macOS, con menú interactivo
bash scripts/install-local.sh

# Instalar en modo desarrollo (enlace simbólico)
bash scripts/install-local.sh symlink

# Instalar mediante copia
bash scripts/install-local.sh copy

# Mostrar ruta / desinstalar
bash scripts/install-local.sh location
bash scripts/install-local.sh uninstall

# Crear ZIP listo para instalar
bash scripts/build.sh

# Validar paquete y notas sin conectar a ningún servicio
bash scripts/publish.sh --check

# Validar configuraciones y versiones compatibles sin publicar
bash scripts/publish.sh --preflight

# Publicar en CurseForge y Wago (requiere configuración)
bash scripts/publish.sh

# Publicar solo en un servicio
bash scripts/publish.sh --only curseforge
bash scripts/publish.sh --only wago
```

Por defecto el instalador detecta `/Applications/World of Warcraft/_retail_/Interface/AddOns` en macOS. Puedes establecer otra ruta con `WOW_RETAIL="/ruta/a/Interface/AddOns"`.

`scripts/build.sh` empaqueta únicamente `Waygate.toc`, los Lua/XML declarados y las texturas necesarias en `Art/`; deja los originales de `Assets/` fuera del ZIP. Los archivos finales se guardan en `releases/`.

Para publicar, copia `.env.example` a `.env` y configura `CF_API_KEY`, `CF_PROJECT_ID`, `WAGO_API_KEY` y `WAGO_PROJECT_ID`. El archivo `.env` está excluido de Git. Las notas de versión se obtienen de `CHANGELOG.md` y la versión de `Waygate.toc`. Para elegir un parche distinto del primer identificador de interfaz del TOC, configura `WOW_VERSION`.

**No se ha realizado ninguna publicación en CurseForge ni Wago.** Primero deben configurarse los proyectos y verificarse el addon en WoW.

## Arte gráfico

La identidad visual de Waygate utiliza un portal arcano azul, remates dorados y detalles violetas. El repositorio incluye el icono pequeño en `Assets/Waygate-Icon-32.png` y su textura TGA para el juego en `Art/WaygateIcon.tga`, además de vistas previas del banner, emblema y fondo en `Assets/*-preview.jpg`. Los originales de alta resolución se conservan en el paquete gráfico del proyecto y todavía no se han incorporado a GitHub.

## Desarrollo

El código y el catálogo están preparados para evolucionar mediante contribuciones, revisiones y pruebas en el cliente de World of Warcraft.

### Destination preview (0.5.0)

Right-click a teleport in the Waygate map tab and select Show destination on map. The option is disabled for variable or unknown destinations. The curved return arrow beside the search box restores the previous map; hover over the arrow or destination pin for preview precision. The native quest-log settings gear above the scrollbar controls learning, export, the destination icon (on by default), and direct right-click navigation (off by default). With direct navigation enabled, Shift + right-click retains the options menu; variable destinations always retain it. Hiding the icon does not prevent navigation or return to the previous map. Waygate does not create, replace or remove Blizzard user waypoints. Cooldowns do not prevent previews.

Waygate uses character-local observed arrivals when available, then a uniquely matched Blizzard dungeon entrance, then documented entrance or teleport landmark coordinates (see `MapPreview.lua`). Entrance markers are approximate, not verified arrival points. If only a zone is known, the zone opens without a marker. Variable, home and unclassified destinations are excluded. Learning is conservative: a Waygate activation, matching successful spell, transition and valid destination position must all be observed. Some teleports will not produce the required events; their coordinates remain unknown. Export contains only teleport keys, map IDs and normalized coordinates. No external service is contacted in game.

The offline catalog contains 84 individually sourced spell locations (72 dungeon/raid entries and 12 mage teleports). All are approximate; sources include Wowhead, Method, NextTier and Warcraft Wiki. The full catalog is not a measurement of arrival points. The validation test checks coverage, identifier/map consistency, coordinate bounds and exclusion of variable destinations.

### Funcionalidades futuras (sin implementar)

- **Recomendador del teletransporte más cercano al mapa (prioridad propuesta: alta).** Añadir una opción en Waygate para encontrar, desde la zona del mapa que el jugador está consultando (no necesariamente su ubicación actual), el teletransporte propio que deje más cerca del destino. Mostrar el nombre, icono, zona de llegada, distancia aproximada cuando sea comparable y tiempo de reutilización; permitir activar el teletransporte mediante el clic seguro existente. Por ejemplo, al consultar Vega de Tuercespina, sugerir el portal a Karazhan si es realmente la mejor alternativa disponible. Considerar hechizos, objetos, juguetes y piedra de hogar si se conoce su ubicación, respetando facción, clase, requisitos de uso y equipamiento temporal. Priorizar opciones listas para usar y mostrar alternativas en reutilización por separado. Transformar coordenadas de llegada y del objetivo a un sistema geográfico común cuando la API lo permita; para una zona sin punto seleccionado usar una referencia representativa, identificada como aproximada. No comparar coordenadas normalizadas de mapas distintos ni inventar distancias: si faltan datos, usar una estimación por zona claramente etiquetada o no recomendar. Excluir destinos aleatorios o desconocidos. La primera versión recomendará proximidad geográfica, no tiempo real de viaje ni rutas óptimas entre continentes. Mantener la interfaz compacta y el modo opcional. Pendiente de diseño e implementación.

- Modo coleccionista opcional: mostrar teletransportes no desbloqueados y filtrar los pendientes, con progreso, requisitos de obtención y previsualización, respetando clase, facción y la diferencia entre objetos no obtenidos y no presentes en las bolsas. Mantener desactivado por defecto. Pendiente de diseño.

Los destinos dependientes de facción se resuelven por personaje: los anillos del club de lucha usan el mapa de su variante y la piedra de hogar de la ciudadela y la brújula del almirante usan la región de Draenor correspondiente. Sin facción conocida, los destinos dependientes permanecen sin ubicación fija.
