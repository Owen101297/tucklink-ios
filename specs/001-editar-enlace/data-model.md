# Phase 1: Data Model — Editar enlace

## Enlace (`links[]`)

| Campo | Tipo | Editable por esta feature | Reglas |
|---|---|---|---|
| `id` | string | No | Único; generado como `link_<timestamp>` (los importados pueden traer otro valor) |
| `url` | string | No | Debe empezar por `http://` o `https://`; se abre con `rel="noopener noreferrer"` |
| `title` | string | **Sí** | `trim()`; 1–80 caracteres tras guardar; si el usuario lo deja vacío → `getDomain(url)` |
| `topicId` | string | **Sí** | Debe existir en `topics[]`; si no existe al guardar, se conserva el valor anterior |
| `createdAt` | string (ISO 8601) | No | Inmutable; se usa para agrupar por fecha |

**Invariantes**

- Después de guardar, `title` nunca es vacío ni contiene solo espacios.
- Un enlace pertenece exactamente a un tema.
- Editar no altera `id`, `url` ni `createdAt`.
- El orden de `links` no cambia al editar (la lista se ordena por `createdAt` al renderizar).

## Tema (`topics[]`)

| Campo | Tipo | Reglas |
|---|---|---|
| `id` | string | Único y estable |
| `name` | string | Se escapa al renderizar |
| `emoji` | string | Se muestra junto al nombre |

**Invariante**: ningún tema existente se renombra ni se elimina en esta feature. Crear temas sigue siendo responsabilidad del flujo actual.

## Respaldo (`exportData` / `importData`)

```json
{
  "app": "Links",
  "exportedAt": "2026-12-03T12:00:00.000Z",
  "topics": [{ "id": "general", "name": "General", "emoji": "📌" }],
  "links": [
    {
      "id": "link_1700000000000",
      "url": "https://example.com",
      "title": "Ejemplo",
      "topicId": "general",
      "createdAt": "2026-12-03T11:00:00.000Z"
    }
  ]
}
```

**Compatibilidad**

- La forma no cambia: `title` ya formaba parte del contrato.
- Un respaldo generado antes de la feature se restaura sin transformación; sus títulos serán dominios.
- Un respaldo generado después se restaura en versiones anteriores de la app sin errores (el título se ignora o se muestra igual, porque el campo ya existía).

## Estado efímero de la edición (no persistido)

| Variable | Tipo | Propósito |
|---|---|---|
| `editingLinkId` | string \| null | Enlace cuya hoja está abierta |
| `editingTopicId` | string \| null | Tema seleccionado dentro de la hoja |
| `lastFocusedElement` | Element \| null | Elemento al que devolver el foco al cerrar |

Este estado vive solo en memoria: no se escribe en `localStorage` ni se exporta.

## Transiciones

```text
[lista] --abrir(id)--> [hoja abierta: editingLinkId=id, editingTopicId=tema actual]
[hoja abierta] --guardar--> [valida → persiste → refresca lista → toast] --> [lista]
[hoja abierta] --cancelar/Escape/overlay--> [lista sin cambios]
[hoja abierta] --enlace eliminado--> [cierra sin error] --> [lista]
```
