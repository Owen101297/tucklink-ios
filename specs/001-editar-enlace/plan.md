# Implementation Plan: Editar enlace (título y tema)

**Branch**: `001-editar-enlace` | **Date**: 2026-12-03 | **Spec**: [spec.md](./spec.md)

**Input**: Feature specification from `/specs/001-editar-enlace/spec.md`

## Summary

Añadir una acción "Editar" (lápiz) a cada fila de enlace que abre una hoja inferior estilo iOS con el título vigente y el tema actual precargados. Guardar actualiza el título visible y/o el tema, persiste en `localStorage`, refresca la lista y los contadores, y respeta el foco y el teclado. Sin dependencias nuevas, sin build y sin cambios en el formato del respaldo: el campo `title` ya existe en el modelo.

## Technical Context

**Language/Version**: HTML5 + JavaScript ES2022 (vanilla, sin transpilación)

**Primary Dependencies**: Tailwind CSS (CDN) y Motion 12 (CDN, opcional y tolerante a fallos). No se añaden dependencias.

**Storage**: `localStorage` del dispositivo, claves `tucklink_items_v1` y `tucklink_topics_v1`. Respaldo manual en JSON.

**Testing**: Verificación en navegador real (Playwright vía MCP: DOM, consola y persistencia) + recorrido manual en viewport móvil. El repo no tiene suite automatizada ni runner.

**Target Platform**: PWA instalable en Safari iOS (modo standalone) y navegadores de escritorio modernos. Viewport mínimo soportado: 320 px.

**Project Type**: Aplicación web de una sola página, solo frontend, sin backend.

**Performance Goals**: El cambio se refleja en la lista en menos de 1 s percibido, sin recargar. Sin peticiones de red adicionales.

**Constraints**: Funciona sin conexión; no romper `prefers-reduced-motion`; respetar el contrato de datos existente; subir `VERSION` del service worker; escapar todo texto de usuario.

**Scale/Scope**: Un usuario por dispositivo, cientos o miles de enlaces, render completo de la lista filtrada (comportamiento actual). La feature toca 1 archivo de aplicación y 1 línea del service worker.

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

| Principio | Gate | Resultado |
|---|---|---|
| I. Vanilla y sin build | ¿Se añaden bundler, framework o dependencia? | ✅ PASS — solo HTML/CSS/JS existentes |
| II. Datos y respaldo (NO NEGOCIABLE) | ¿Cambia el esquema o el JSON de respaldo? | ✅ PASS — se reutiliza `title`; formato intacto; sin migración |
| III. iOS HIG | ¿Se reutilizan patrones y tokens? | ✅ PASS — hoja inferior, springs, claro/oscuro, reduced-motion |
| IV. Accesibilidad AA | ¿Foco, nombres accesibles, teclado, aria-live? | ✅ PASS con tareas explícitas (foco atrapado, `role="dialog"`, `aria-live`) |
| V. Offline y SW | ¿Se incrementa `VERSION`? | ✅ PASS — `tucklink-v1` → `tucklink-v2` |
| VI. Seguridad de renderizado | ¿Hay texto de usuario en atributos inline? | ✅ PASS — la acción usa delegación con `data-*`; el título se escapa |
| VII. Verificación en navegador | ¿Hay escenarios ejecutables? | ✅ PASS — `quickstart.md` con Playwright + manual |

**Post-design re-check**: sin violaciones. No se requiere Complexity Tracking.

## Project Structure

### Documentation (this feature)

```text
specs/001-editar-enlace/
├── plan.md              # Este archivo
├── research.md          # Fase 0: decisiones y alternativas
├── data-model.md        # Fase 1: entidades y validaciones
├── quickstart.md        # Fase 1: escenarios de validación
├── contracts/
│   └── storage.md       # Contrato de localStorage y respaldo JSON
├── checklists/
│   └── requirements.md
└── tasks.md             # Fase 2 (/speckit.tasks)
```

### Source Code (repository root)

```text
tucklink_estilo_apple_ios.html   # Única app: markup, estilos y lógica
sw.js                            # VERSION del shell precacheado
manifest.json                    # Sin cambios
icons/ , splash/                 # Sin cambios
```

**Structure Decision**: Proyecto de un solo archivo. La feature se implementa dentro de `tucklink_estilo_apple_ios.html` (markup de la hoja, estado, render y handlers) y un cambio de `VERSION` en `sw.js`. No se crean módulos ni archivos JS nuevos: hacerlo rompería el principio I y el modelo de precacheo actual.

## Design Decisions

### D1. Acción por fila: botón lápiz + delegación de eventos

- Se añade un botón de lápiz antes de copiar/borrar, con `aria-label="Editar enlace"` y `data-edit-link="<id>"`.
- El clic se maneja con **un solo listener delegado** en `#linksContainer`, buscando `closest('[data-edit-link]')`. Así no se interpola ningún identificador en `onclick` (principio VI), aunque el enlace venga de un respaldo importado.
- En 320 px la fila pasa de 2 a 3 acciones. Los botones se mantienen en 32×32 px (≥ 24 px de WCAG 2.2 AA); si el ancho aprieta, se reduce el `gap` y no el área táctil.

### D2. Hoja inferior reutilizando el patrón existente

Nuevo bloque `#editLinkModal` con la misma estructura visual que `#backupModal`: overlay `bg-black/40 backdrop-blur-sm`, contenedor `rounded-t-[24px]`, tirador, cabecera, contenido y fila de acciones Cancelar/Guardar. Entrada con la clase existente `animate-ios-sheet`; salida con una animación CSS nueva de 0.22 s (`animate-ios-sheet-out`) que también se desactiva con `prefers-reduced-motion`. No se toca el bloque de Motion para no acoplarse a un CDN opcional.

### D3. Edición de una sola hoja con título + tema

Un único formulario edita ambos campos (evita dos viajes y dos estados). El título es un `<input>` con `maxlength="80"`, con un botón secundario "Usar dominio" que rellena el campo con `getDomain(url)`. El tema se elige con píldoras, reutilizando el lenguaje visual de `#quickTopicSelector`, pero con estado propio (`editingTopicId`) para no alterar el tema seleccionado para guardar.

### D4. Estado explícito y mínimo

```js
let editingLinkId = null;   // enlace en edición
let editingTopicId = null;  // tema elegido dentro de la hoja
let lastFocusedElement = null;
```

Ningún cambio en la forma de `links` ni de `topics`.

### D5. Guardado y casos límite

- `title = input.value.trim()`; si queda vacío, `title = getDomain(link.url)`; se recorta a 80 caracteres.
- Si el enlace ya no existe (fue eliminado), se cierra la hoja sin error.
- Si `editingTopicId` no existe entre los temas, se conserva el tema actual del enlace.
- Tras guardar: `saveToStorage()` → `renderTopicsBar()` → `renderLinks()` → `closeEditModal()` → `showToast('Enlace actualizado')`.
- Cancelar (botón, Escape o clic en el overlay) no modifica el modelo.

### D6. Accesibilidad de la hoja

`role="dialog"`, `aria-modal="true"`, `aria-labelledby` apuntando al título. Foco inicial en el input tras la animación. Trampa de foco con un helper local que cicla Tab/Shift+Tab entre elementos enfocables de la hoja. `Escape` cierra. Al cerrar, el foco vuelve al botón que abrió la hoja. Se añade `role="status" aria-live="polite"` al toast existente.

### D7. Sin cambios en datos ni respaldo

`title` ya se guarda y ya se exporta/importa. Los enlaces antiguos siguen mostrando el dominio hasta que se renombren. No hay migración ni versión nueva de claves.

## Risks & Deferred Work

| Riesgo | Mitigación |
|---|---|
| Tres acciones aprietan la fila en 320 px | Verificación explícita en quickstart; reducir gap antes que área táctil |
| Pérdida de foco al re-renderizar la lista | La hoja se cierra antes de re-renderizar y el foco se restaura al botón de la fila por `data-edit-link` |
| Animación de salida sin Motion | Keyframes CSS + fallback por `animationend` y `setTimeout` |
| Datos importados con `id` malicioso | Delegación con `data-*`; no se interpola el id en `onclick` |

**Deuda detectada (fuera de alcance, no se corrige aquí)**: los botones existentes de copiar y borrar sí interpolan datos en `onclick` (`copyLinkUrl(url)`, `deleteLink(id)`), lo que es explotable con un respaldo JSON manipulado. Se registrará como tarea de endurecimiento posterior, no se mezcla con esta feature.

## Complexity Tracking

> Sin violaciones de la constitución. No aplica.
