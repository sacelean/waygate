## 0.8.1

- Compact the map header: move Favorites-only and manual Refresh into the settings gear, keep the return arrow next to search, and show preview precision in tooltips instead of a persistent label.
- Resolve Murder Row and The Blinding Vale dungeon names from native localized journal/map IDs rather than relying on spell descriptions. Preserve outdoor destination maps and existing approximate entrance coordinates.
- Add regression tests for localized dungeon labels and explicit journal matching.

## 0.8.0

- Remember previously detected teleport items per character and show absent items in gray, preserving map previews and favorites while disabling teleport actions.
- Optional Syndicator integration reports cached personal bank, warband bank, mail and (opt-in) other characters for catalogued or remembered item IDs. Live inventory takes precedence.
- Add tracking options and forget action for unknown-location absent items; keep shared Hearthstone appearances limited to usable variants.

## 0.7.4

- Fix premature temporary-equipment restoration warnings after teleporting: wait for inventory updates and loading screens, confirm the original item GUID, and avoid repeated swaps during verification. Preserve manual equipment changes and keep genuine failures recoverable.
- Add regression tests for delayed equipment GUIDs, world transitions and real restoration failures.

## 0.7.3

- Add a persistent, account-wide ignore list for individual teleports and the shared Hearthstone entry, with a restore menu in the map settings. Favorites and learned locations are retained.
- Choose enabled Hearthstone appearances from the shared row context menu or map settings; random selection excludes disabled variants, including when all variants are disabled.
- Refresh secure rows immediately outside combat and prevent hiding an item with an active temporary equipment transaction. Localize the new menus and add regression tests.

## 0.7.2

- Exclude Hearthstone card-game items and toys from teleport discovery across locales. Do not treat the word Hearthstone (or localized equivalents) by itself as a travel effect; registered hearthstones and genuine travel effects remain supported.
- Add regression tests for card-game false positives and correct the neighborhood map fixtures in the housing preview test.

## 0.7.1

- Learn owned housing plot coordinates from the native neighborhood map after visiting the neighborhood; store by house, neighborhood and plot, shared across the account. Invalidate locations after moving or relinquishing a house.
- Preview the neighborhood even before learning the plot when Blizzard supplies its map ID, and use the existing marker visibility, right-click navigation and learning preferences. Personal housing identifiers and coordinates are excluded from arrival exports.
- Fix a pre-existing malformed assertion in the locale validation test and add housing map regression tests.

## 0.7.0

- Discover owned houses asynchronously through Blizzard's Housing API, with separate destinations, neighborhood names, plot numbers, favorites and configurable Housing section ordering.
- Use Blizzard secure teleporthome and returnhome actions, display the shared housing travel cooldown, and offer return only when the game reports it is available.
- Localize Housing labels across all supported languages and add regression coverage for ownership, return availability and secure row attributes. Live-client verification is still required.

## 0.6.0

- Correct the six Brawler's Guild ring variants to their faction-specific maps (Bizmo's Brawlpub or Brawl'gar Arena); respect faction restrictions and resolve Garrison Hearthstone and Admiral's Compass to the character's Draenor region. Unknown factions retain variable destinations, and no arrival coordinates are invented.
- Refine localized map-preview and equipment labels; use Blizzard's localized expansion names with a translated fallback, and validate all supported locale keys automatically.
- Redesign the map sidebar with two columns per continent, full-width collapsible section headers and UTF-8-safe ellipses for long labels; retain complete names in tooltips.
- Increase icon size and spacing and vertically center single- and two-line destination labels.
- Move favorite and destination-preview actions to the native right-click context menu; retain the favorites-only filter and secure left-click teleport activation.
- Promote favorites to a dedicated section without duplicates, prioritize the current expansion and faction home continents, and order remaining regions by relevance.
- Add smart, alphabetical and persistent custom section ordering, including manual movement and restoration of the default order.
- Replace automatic Blizzard waypoint creation with independent map-icon visibility and optional direct right-click navigation; Shift + right-click retains the context menu.
- Localize the new settings and menu labels across all supported locales and extend regression tests for layout, ordering, preferences and map-pin behavior.

## 0.5.1

- Temporary equipment: real equipped-slot cooldown, live countdown, green ready border, duplicate-click protection and restoration regression tests.
- Discover learned spellbook flyout entries, additional item/toy use effects, request missing item data, and retain discovered toys across collection filter changes.
- Add six documented catalog entries and five approximate mage arrival markers. Treat Darnassus and Undercity spells as phase-dependent rather than fixed points.
- Guard optional map APIs and add combat/reconnect recovery checks. Live client and third-party addon compatibility remain to be tested.

## 0.5.0

- Harden temporary equipment transactions: verify the original item GUID, recover empty slots when bag space and the client allow it, isolate delayed callbacks, and preserve manual equipment changes.
- Reduce map marker recovery checks to four per second; retain native pin redraw recovery.
- Coalesce and partition character discovery by inventory, spells and toys; cache map metadata and localized row labels, and skip unchanged list redraws.
- Read each cooldown once per tick and update native cooldown widgets only on changes.
- Bind arrival observations to the cast GUID, deduplicate retries, expire abandoned observations, and skip equip-only actions.

- Compact the sidebar header: native quest-log settings gear above the scrollbar, curved return arrow and preview precision between Favorites and Refresh; reclaim one row for destinations.

- Refine the destination pin to a compact native-style portal over a smaller round gold or violet ring with a warm gray-brown gradient. The marker is static; remove the optional animation and its setting.

- Fix destination markers obscured by native map layers: use a topmost Blizzard map pin with a high-contrast frame, native scaling and redraw handling.

- Show the localized area on the first line and a known city/dungeon/location on the second; remove the separate cooldown text, retaining the native icon cooldown. Unknown specific locations are not invented.

- Expand the sourced location catalog from 8 to 79 spells, covering both Midnight seasonal pools, earlier dungeons/raids and documented mage teleport landmarks. Keep unverified and variable arrivals unmarked.

- Preview fixed teleport destinations on the world map, with an independent marker, back navigation and optional waypoint creation without replacing an existing one.
- Prefer locally observed arrivals, then matched Blizzard dungeon entrances, then sourced approximate coordinates; otherwise open the zone only.
- Variable, home and unclassified destinations are excluded from preview and learning. Arrival observations are character-local and exportable without character identifiers.
- Add preview settings, translations and offline catalog/learning tests.

## 0.4.1

- Restore localized city and outdoor destination names when multiple teleports share a zone. Keep dungeon-specific labels and cooldown countdowns.

## 0.4.0

- Live cooldown countdowns and destination labels for dungeon portals.
- Catalog metadata and initial corrections; added Teleport: Moonglade.
- Per-character equipment recovery, item GUID tracking and cooldown-aware clicks.

## 0.3.4

- Localización automática de textos de interfaz, tooltips y mensajes de equipamiento para los idiomas de Retail, con inglés como respaldo.
- Ampliadas las heurísticas de detección de nombres y descripciones localizados.

## 0.3.3

- Eliminado el botón Todos; Favoritos utiliza una casilla nativa de Blizzard con estado visible. El buscador conserva su propio control de borrado.

## 0.3.2

- Equipamiento temporal de objetos de teletransporte: guarda la ranura original, equipa con un clic seguro y permite usar el objeto con otro clic.
- Intenta restaurar el equipo al finalizar o cancelar el lanzamiento, fuera de combate. Si la API lo impide, permite restaurar mediante otro clic seguro en el destino.
- No modifica hechizos ni juguetes.

## 0.3.1

- Corregida la fase de activación de los botones seguros: el clic sobre el destino ejecuta la acción al soltar el botón izquierdo, independientemente de ActionButtonUseKeyDown.
- El indicador de reutilización no intercepta el ratón; resaltado de la fila al pasar el cursor.

## 0.2.9

- Atenuado un 28 % el brillo del icono dorado inactivo para integrarlo mejor con las pestañas nativas. El icono seleccionado conserva sus colores originales.

## 0.2.8

- Rehechos ambos iconos de pestaña a partir del emblema original de alta resolución, conservando el arco, las runas y el remolino.
- La textura inactiva es un dibujo dorado detallado y transparente, no una silueta rellena sin detalles.
- La pestaña seleccionada muestra el portal original a todo color y con transparencia.
- Texturas TGA RGBA de 64 píxeles para mejor calidad al reducirlas a 30 píxeles dentro de Blizzard.
- Añadido un generador reproducible desde el arte original y pruebas de transparencia y detalle.
- No se cambia el tamaño de la pestaña, la ventana ni el scroll.

## 0.2.7

- Corregido el fondo negro del icono de Waygate: convertido el TGA original de 24 bits a un icono de 32 bits con transparencia real.
- Añadida una textura dorada transparente específica para la pestaña inactiva, usando la misma silueta y tonos similares a las pestañas de Misiones, Eventos y Leyenda.
- Cuando Waygate está seleccionada se utiliza la textura original a todo color, también con fondo transparente.
- Eliminados los tintes por vértice, capas de color sólido y máscaras que provocaban recuadros o colores incorrectos.
- El instalador y paquete ZIP incluyen ambas texturas y CI comprueba su transparencia.

## 0.2.6

- Todas las variantes desbloqueadas de la piedra de hogar que comparten destino se muestran como una única entrada «Piedra de hogar».
- Al utilizarla fuera de combate, se selecciona aleatoriamente una variante adquirida; con varias variantes disponibles se evita repetir la animación anterior consecutivamente.
- La selección se prepara mediante atributos de botones seguros antes del uso. En combate se utiliza la variante ya preparada, sin modificar atributos protegidos.
- Icono y nombre únicos, favoritos compartidos y migración de favoritos individuales existentes.
- El catálogo se actualiza al conseguir o perder variantes; «Recuerdo astral» y otros teletransportes diferentes mantienen sus propias entradas.
- Pruebas automáticas de agrupación, aleatoriedad y cambios de disponibilidad.

## 0.2.5

- Lista de teletransportes más compacta: eliminadas las filas independientes de nombres de zonas.
- Se mantienen exactamente las cabeceras desplegables de continentes de Blizzard.
- Cada teletransporte muestra directamente el nombre localizado de la zona de destino, en lugar del nombre del hechizo u objeto.
- En destinos variables o sin correspondencia geográfica se conserva el nombre del origen, para evitar asignaciones incorrectas.
- El tooltip conserva el nombre y la descripción original del objeto o hechizo; se mantiene la búsqueda por nombre y zona.

## 0.2.4

- Invertido el color de la pestaña Waygate: inactiva dorada como las pestañas de Blizzard, activa con el portal original a todo color.
- Eliminada la capa de color sólido y su máscara, que podían mostrar un bloque amarillo en vez del icono.
- Conservado el resaltado de selección nativo del mapa.

## 0.2.3

- Corregida la regresión de la rama 0.2.x que podía impedir que apareciera la pestaña Waygate.
- El panel se inicializa antes de la detección dinámica de teletransportes, por lo que un error del escáner no bloquea la interfaz.
- Los eventos opcionales se registran solo cuando el cliente los admite; los incompatibles no detienen la carga.
- La integración vuelve a comprobarse al abrir el mapa, también cuando Blizzard lo carga de forma diferida.
- Añadida una prueba automática de inicialización de la pestaña y de registro defensivo de eventos.

## 0.2.2

- Icono activo con una silueta dorada sólida usando una máscara de la textura de Waygate.
- Icono inactivo gris; el estado continúa siguiendo el modo de pestaña del mapa de Blizzard.
- Actualización adicional del aspecto al mostrar la pestaña, sin cambiar el tamaño de los iconos ni el marco.

## 0.2.1

- El icono de Waygate se muestra en dorado cuando su pestaña está seleccionada, con la estética de las pestañas de Blizzard.
- Cuando Waygate no está activa, el icono se presenta en gris atenuado.
- La apariencia se sincroniza con los cambios de pestaña y al volver a abrir el mapa.

## 0.2.0

- Reconstrucción dinámica del catálogo para el personaje en lugar de mostrar un inventario fijo de IDs.
- Escaneo del libro de hechizos: portales, teletransportes aprendidos y habilidades detectables por nombre.
- Búsqueda de objetos de viaje en bolsas y ranuras equipadas, incluida detección por hechizo de uso.
- Detección de juguetes desbloqueados, con IDs conocidos y búsqueda complementaria en la colección filtrada.
- Refresco automático ante cambios de hechizos, bolsas, equipamiento, juguetes, profesión, reputación y logros; aplazamiento durante combate.
- Compatibilidad con acciones seguras de juguetes; correcciones de nombres, iconos y agrupación de destinos variables.
- Nuevos registros de ingeniería, capas de hermandad, anillo de Dalaran y objetos de viaje.
- Se conserva la pestaña nativa del mapa y no se reintroducen comandos de chat ni ventanas flotantes.

## 0.1.10

- Eliminados todos los comandos de chat de Waygate y sus alias.
- Waygate se abre exclusivamente desde la pestaña del mapa del mundo.
- Eliminadas las instrucciones de comandos del README.

## 0.1.9

- Solo los continentes conservan las cabeceras nativas y los botones de expandir/contraer.
- Las zonas se muestran como títulos sencillos, sin cabeceras ni botones de expansión.
- Eliminada por completo la ventana emergente independiente y su módulo Lua.
- Eliminado el botón de lanzamiento de la ventana JcE.
- /wg, /waygate y /tp abren el mapa directamente en la pestaña Waygate.
- El botón de opciones del mapa se sustituye por un filtro de destinos disponibles, sin abrir otra ventana.
- Se mantienen favoritos, búsqueda, tooltips, reutilizaciones y el marco nativo del mapa.

## 0.1.8

- Cabeceras de continentes con el estilo de los grupos de Misiones: fondo nativo, texto a la izquierda y controles de expansión + / - de Blizzard.
- Las zonas se muestran como subgrupos con sangría y el mismo sistema de expansión.
- Eliminados los caracteres que se veían como cuadrados en favoritos, opciones y marcadores de agrupación.
- Los favoritos utilizan casillas de selección nativas del juego.
- Grupo de piedras de hogar renombrado para evitar dos encabezados idénticos.
- Se mantienen las dimensiones del panel y la barra de scroll exterior.

## 0.1.7

- La barra de desplazamiento de Waygate ocupa toda la altura del panel, como en Misiones y Leyenda, y continúa fuera del marco.
- Corregida la selección visual de la pestaña Waygate tras /reload y al abrir el mapa.
- El portal solo queda resaltado cuando la vista activa es Waygate; Misiones, Eventos y Leyenda conservan su selección independiente.
- Se mantiene el tamaño actual del marco y el contenido de Waygate.

## 0.1.6

- La barra de desplazamiento de Waygate se sitúa fuera del borde ornamental, como en Leyenda del mapa.
- Se mantiene intacto el tamaño y la posición del marco lateral.
- El contenido aprovecha el ancho interior y conserva los filtros, categorías y favoritos.

## 0.1.5

- Marco de la pestaña Waygate adaptado al marco ornamental del registro de misiones de Blizzard.
- Barra de desplazamiento nativa, con el mismo estilo que Leyenda del mapa.
- Fondo y tipografía del panel integrados con la interfaz del mapa.
- Controles de filtro menos intrusivos y cabeceras sin recuadros sólidos.
- Se conservan las pestañas Misiones, Eventos y Leyenda, y las opciones de Waygate.

## 0.1.4

- Waygate se incorpora como cuarta pestaña nativa del panel lateral del mapa, junto a Misiones, Eventos y Leyenda.
- Eliminados los botones duplicados para cambiar entre Waygate y Misiones.
- Los filtros geográficos, el buscador y los favoritos se muestran dentro de la pestaña Waygate.
- Se conserva la ventana independiente mediante `/wg` y `/tp`.

## 0.1.3

- Pestaña de Waygate integrada en el panel lateral del mapa del mundo.
- Pestaña para regresar a las misiones sin cerrar el mapa.
- Buscador, favoritos y agrupación por continente y zona dentro del panel.
- Reutilizaciones, tooltips y acciones de teletransporte desde el mapa.
- La ventana independiente sigue disponible mediante `/wg` y `/tp`.

## 0.1.2

- Ventana de teletransportes organizada por continente y zona de destino.
- Búsqueda, favoritos y opciones persistentes.
- Icono de Waygate, accesos a hechizos, objetos y juguetes.
- Integración opcional con las ventanas de JcE y mapa.
- Herramientas de empaquetado, instalación y publicación.
