# Contract: almacenamiento local y respaldo

Este proyecto no expone una API de red. Sus contratos públicos son los datos que el usuario puede respaldar y restaurar, y que la app debe seguir leyendo entre versiones.

## 1. Claves de `localStorage`

| Clave | Contenido | Formato |
|---|---|---|
| `tucklink_items_v1` | Array de enlaces | JSON serializado |
| `tucklink_topics_v1` | Array de temas | JSON serializado |
| `tucklink_install_dismissed_v1` | Banner de instalación oculto | `"1"` o ausente |

**Garantías**

- Las claves no cambian de nombre en esta feature.
- Si el contenido está corrupto, la app cae a `DEFAULT_TOPICS` y `links = []` (comportamiento actual, no se modifica).
- Escribir un valor inválido en `title` o `topicId` no debe romper el render.

## 2. Objeto de respaldo

```json
{
  "app": "Links",
  "exportedAt": "<ISO 8601>",
  "topics": [ { "id": "<string>", "name": "<string>", "emoji": "<string>" } ],
  "links": [
    {
      "id": "<string>",
      "url": "<string http(s)>",
      "title": "<string>",
      "topicId": "<string>",
      "createdAt": "<ISO 8601>"
    }
  ]
}
```

**Reglas de exportación**

- Se exportan todos los enlaces y temas, sin filtrar por el tema activo.
- `exportedAt` es la fecha de generación.

**Reglas de importación (no cambian en esta feature)**

- Se acepta el archivo si `links` es un array; `topics` es opcional.
- Si `topics` falta, se conservan los temas actuales.
- Un JSON inválido muestra el toast "Archivo inválido" y no modifica nada.
- La importación reemplaza el conjunto completo de enlaces (no fusiona).

## 3. Semántica de `title`

- `title` es el texto que se muestra como nombre del enlace.
- Si está vacío o ausente, la interfaz muestra `getDomain(url)`.
- Tras esta feature, un título guardado por el usuario puede no coincidir con el dominio; eso es válido y esperado.
- El título es texto plano: se escapa al renderizar y nunca se interpreta como HTML.

## 4. Invariantes que la feature debe preservar

1. Un respaldo anterior a esta feature se restaura sin pérdida de enlaces, temas ni fechas.
2. Un respaldo posterior se restaura correctamente en la versión anterior (los campos son los mismos).
3. Guardar una edición no crea claves nuevas ni modifica el nombre de las existentes.
4. Editar un enlace no altera otros enlaces ni otros temas.
