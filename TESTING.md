# Waygate 0.5.1 — comprobación en Retail

Las pruebas Lua simulan las APIs; no sustituyen al cliente real. Ejecutar con errores Lua visibles y una copia de SavedVariables si se desea conservar los datos de prueba.

| Caso | Resultado esperado |
|---|---|
| Capa/anillo/abalorio de viaje en bolsas | Primer clic equipa; cuenta atrás real; borde verde al terminar; segundo clic lanza; equipo original restaurado. |
| Ranura vacía, dos anillos idénticos, bolsas llenas, cursor ocupado | No perder ni sustituir otro objeto; restaurar la copia original por GUID o mantener la recuperación pendiente. |
| Objeto de viaje ya equipado, juguete, hechizo | Un clic; sin sustitución temporal. |
| Clic durante reutilización, doble clic, lanzamiento cancelado | No activar prematuramente; restaurar tras interrupción; permitir reintentar un clic rechazado sin evento. |
| Entrar en combate antes de restaurar, /reload, desconectar tras equipar | No modificar atributos protegidos en combate; recuperación al salir del combate o volver a entrar. |
| Abrir/cerrar mapa, cambiar de pestaña, mapa con HandyNotes/Leatrix Maps u otro addon instalado | Sin errores Lua, taint, pestañas duplicadas ni pérdida de marcadores de terceros. Probar primero Waygate solo y luego cada combinación. |
| Hechizo dentro de desplegable, objeto con datos inicialmente sin cargar, juguete registrado oculto por filtros | Aparecer tras aprendizaje/carga; no alterar filtros de la colección. |
| Darnassus y Entrañas en distintas fases | Sin marcador de llegada fijo engañoso. |
| Cinco nuevas entradas de coordenadas de mago | Marcador aproximado en el mapa correcto; tras un viaje real, solo marcar como observado si se confirma el lanzamiento y la transición. |
| Previsualización, regreso y waypoint previo | Mantener el waypoint del jugador y los demás marcadores. |

Registrar versión del cliente, idioma, clase, ID del objeto/hechizo y resultado. Para una ubicación errónea, exportar la observación desde las opciones de Waygate sin compartir datos identificativos.

## Fuentes de las nuevas entradas

- https://www.wowhead.com/item=142298
- https://www.wowhead.com/item=129276
- https://www.wowhead.com/item=37118
- https://www.wowhead.com/item=136849
- https://www.wowhead.com/item=140493
- https://www.wowhead.com/item=142542

Los puntos de mago proceden de las fuentes individuales de `MapPreview.lua`; son aproximaciones documentadas, no mediciones realizadas en el cliente.
