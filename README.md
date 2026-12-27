# Waygate

Waygate es un addon para **World of Warcraft Retail** que reúne accesos a teletransportes en una **pestaña integrada en el mapa del mundo**, organizados por **continente y zona de destino**.

## Funcionalidades

- Navegación geográfica: continente → zona.
- Búsqueda por nombre de destino o teletransporte.
- Continentes plegables con las cabeceras nativas de Misiones; zonas como etiquetas de texto sin cabecera ni controles de expansión.
- Favoritos y filtro para mostrar únicamente los favoritos.
- Indicadores de disponibilidad, iconos, tooltips y reutilizaciones.
- Accesos a hechizos de clase, objetos, juguetes y algunos portales de mazmorras.
- Pestaña propia dentro del panel lateral del mapa del mundo, junto a Misiones, Eventos y Leyenda.
- Cambio entre **Waygate** y **Misiones** desde el lateral del mapa, conservando el mapa visible.
- Preferencias persistentes.

## Instalación

1. Descarga el código desde GitHub y coloca la carpeta del addon con el nombre `Waygate` dentro de `World of Warcraft/_retail_/Interface/AddOns/`.
2. Reinicia el juego o recarga la interfaz y actívalo desde la lista de addons.
3. Abre el mapa del mundo y pulsa la pestaña **Waygate**, o usa `/wg`.

## Comandos

| Comando | Acción |
| --- | --- |
| `/wg`, `/waygate` | Abrir el mapa y seleccionar Waygate |
| `/tp` | Acceso rápido a la pestaña Waygate |
| `/wg config` | Mostrar los comandos disponibles en el chat |
| `/wg disponibles` | Alternar el filtro de destinos disponibles |
| `/wg tooltips` | Activar o desactivar las descripciones |
| `/wg reset` | Desplegar nuevamente todos los continentes |

## Organización del catálogo

Los destinos se clasifican según los datos de mapa del juego, utilizando `C_Map`, `UiMapID` y los nombres localizados del cliente. El objetivo es que el usuario encuentre cada destino según el lugar al que llega.

El catálogo de destinos se declara en `Data.lua`. Para añadir un teletransporte, utiliza un identificador de hechizo, objeto o juguete y el identificador de su zona.

## Panel integrado en el mapa

Abre el mapa del mundo y pulsa la pestaña **Waygate**, junto a **Misiones, Eventos y Leyenda** en la barra lateral derecha. Al seleccionar cualquiera de las pestañas de Blizzard, su contenido aparece automáticamente y Waygate deja de mostrarse. El panel Waygate utiliza el marco, el fondo y la barra de scroll del registro de misiones. Solo los continentes utilizan las cabeceras desplegables nativas; las zonas son separadores de texto. El selector mantiene los filtros, el buscador y los favoritos. Los comandos `/wg` y `/tp` abren el mapa directamente en la pestaña Waygate. No existe una ventana flotante adicional.

La integración utiliza las pestañas y el sistema de selección de paneles de Blizzard; no crea botones adicionales de navegación ni altera manualmente el tamaño del mapa. El cambio de pestaña se restringe fuera de combate para respetar las acciones protegidas de WoW.

## Estado del desarrollo

**Versión: 0.1.9 — desarrollo inicial.**

- El catálogo es parcial y continuará ampliándose.
- La compatibilidad con todas las variantes de cliente y las restricciones de combate deben probarse dentro del juego.
- Algunas acciones sobre juguetes y objetos pueden requerir ajustes de la API de WoW.
- Los destinos variables, como la piedra de hogar, se muestran en una sección específica.

## Estructura

```text
Waygate/
├── Waygate.toc
├── Core.lua
├── Data.lua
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
