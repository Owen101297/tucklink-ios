# Quickstart: validar "Editar enlace"

Guía de validación, no de implementación. Cada escenario mapea a los requisitos de [spec.md](./spec.md) y al contrato de [contracts/storage.md](./contracts/storage.md).

## Requisitos previos

- Python 3.11+ (para servir archivos estáticos).
- Un navegador moderno. Opcional: Playwright (MCP o CLI) para automatizar.
- Nada que instalar en el proyecto: no hay build ni dependencias locales.

## Levantar la app

```powershell
python -m http.server 8765
```

Abrir: `http://localhost:8765/tucklink_estilo_apple_ios.html`

> El service worker solo se registra en `https://` o `localhost`, así que este es el entorno correcto para probar la persistencia del shell.

## Datos de prueba

Pegar en la consola del navegador y recargar:

```js
localStorage.setItem('tucklink_topics_v1', JSON.stringify([
  { id: 'general', name: 'General', emoji: '📌' },
  { id: 'trabajo', name: 'Trabajo', emoji: '💼' }
]));
localStorage.setItem('tucklink_items_v1', JSON.stringify([
  { id: 'link_1', url: 'https://www.youtube.com/watch?v=aaa', title: 'youtube.com', topicId: 'general', createdAt: '2026-12-03T10:00:00.000Z' },
  { id: 'link_2', url: 'https://www.youtube.com/watch?v=bbb', title: 'youtube.com', topicId: 'general', createdAt: '2026-12-03T11:00:00.000Z' }
]));
location.reload();
```

## Escenarios

### S1 · Renombrar (US1, FR-001…005, FR-009)

1. Pulsar el lápiz del primer enlace.
2. **Esperado**: se abre la hoja; el campo muestra `youtube.com`; el tema `General` está seleccionado; el foco está en el campo.
3. Escribir `Receta de pasta` y pulsar Guardar.
4. **Esperado**: la fila muestra `Receta de pasta` al instante, el otro enlace sigue diciendo `youtube.com`, y aparece el toast.
5. Recargar la página.
6. **Esperado**: el título renombrado persiste; no hay errores en consola.

### S2 · Mover de tema (US2, FR-007)

1. Editar el segundo enlace, elegir `Trabajo` y guardar.
2. **Esperado**: la fila muestra el chip `Trabajo`; el contador de `General` baja a 1 y el de `Trabajo` sube a 1.
3. Filtrar por `General`.
4. **Esperado**: el enlace movido ya no aparece en la vista filtrada.

### S3 · Volver al dominio (US3, FR-004)

1. Editar un enlace renombrado, borrar todo el texto y guardar.
2. **Esperado**: la fila vuelve a mostrar `youtube.com`.
3. Repetir escribiendo solo espacios.
4. **Esperado**: mismo resultado.

### S4 · Cancelar sin cambios (FR-008)

1. Abrir la edición, cambiar título y tema, y pulsar Cancelar.
2. **Esperado**: nada cambia en la lista ni en los contadores.
3. Repetir cerrando con `Escape` y clicando fuera de la hoja.
4. **Esperado**: mismo resultado en los tres casos.

### S5 · Límites y seguridad de texto (FR-005, FR-006, principio VI)

1. Pegar en el título: `<img src=x onerror="alert('xss')">` y guardar.
2. **Esperado**: se ve el texto literal; no se ejecuta ningún script ni se abre un diálogo.
3. Escribir un título de 200 caracteres.
4. **Esperado**: el campo no admite más de 80.

### S6 · Enlace eliminado durante la edición (edge case)

1. Abrir la edición de un enlace.
2. En la consola, borrar ese enlace de `localStorage` y recargar.
3. Intentar guardar.
4. **Esperado**: la hoja se cierra sin error; la app sigue funcionando.

### S7 · Compatibilidad de respaldo (FR-010, contrato)

1. Con la app ya usada, exportar un respaldo.
2. Restaurarlo.
3. **Esperado**: títulos editados y temas se conservan.
4. Restaurar un respaldo **sin** el campo `title` en sus enlaces.
5. **Esperado**: se restaura; la fila muestra el dominio como respaldo visual.

### S8 · Teclado y lector de pantalla (FR-012)

1. Navegar con `Tab` hasta el lápiz y activarlo con `Enter`.
2. **Esperado**: el foco entra en el campo de título.
3. Pulsar `Tab` varias veces.
4. **Esperado**: el foco no sale de la hoja.
5. Cerrar con `Escape`.
6. **Esperado**: el foco vuelve al lápiz del enlace editado.

### S9 · Sin conexión (FR-011)

1. Con la app cargada una vez (SW activo), poner el navegador en offline.
2. Editar un enlace y guardar.
3. **Esperado**: funciona igual; sin errores de red en consola.

### S10 · Visual (constitución III)

1. Viewport de 320 px: la fila sigue siendo usable, el texto se trunca y las tres acciones no se solapan.
2. Modo oscuro: la hoja y los chips usan los tokens oscuros.
3. `prefers-reduced-motion: reduce`: la hoja aparece y desaparece sin animación.

## Automatización sugerida (Playwright)

- Capturar `console` y `pageerror` en todos los escenarios; debe quedar vacío.
- S1: `page.locator('[data-edit-link="link_1"]').click()`, comprobar `input` precargado, `fill`, `click` en Guardar, `expect` del texto en la fila, `reload()` y volver a comprobar.
- S8: comprobar `document.activeElement` tras abrir, tras `Tab` repetido y tras `Escape`.
- S9: `context.setOffline(true)` después de la primera carga.

## Definition of Done

- [x] S1–S10 pasan en localhost.
- [x] Sin errores ni warnings nuevos en consola.
- [x] `VERSION` de `sw.js` incrementada a `tucklink-v2`.
- [x] `git diff` limitado a `tucklink_estilo_apple_ios.html` y `sw.js` (más artefactos de `specs/`).
