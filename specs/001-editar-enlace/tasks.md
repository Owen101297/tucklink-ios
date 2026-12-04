---
description: "Task list for feature 001-editar-enlace"
---

# Tasks: Editar enlace (título y tema)

**Input**: Design documents from `/specs/001-editar-enlace/`

**Prerequisites**: plan.md, spec.md, research.md, data-model.md, contracts/storage.md, quickstart.md

**Tests**: El repo no tiene runner de tests. La verificación se hace con los escenarios ejecutables de `quickstart.md` (Playwright y manual), y se incluye como tareas explícitas.

**Organization**: Tareas agrupadas por historia de usuario. Todo el código vive en `tucklink_estilo_apple_ios.html`, salvo el bump de `sw.js`; por eso hay pocas tareas paralelizables.

## Format: `[ID] [P?] [Story] Description`

- **[P]**: puede ejecutarse en paralelo (archivo distinto, sin dependencias pendientes)
- **[Story]**: US1, US2 o US3
- Rutas de archivo exactas en cada tarea

## Path Conventions

- App: `tucklink_estilo_apple_ios.html` (raíz)
- Service worker: `sw.js` (raíz)
- Documentación de la feature: `specs/001-editar-enlace/`

---

## Phase 1: Setup (línea base)

**Purpose**: Tener un entorno de verificación antes de tocar código.

- [x] T001 [P] Levantar la app en `http://localhost:8765/tucklink_estilo_apple_ios.html` con `python -m http.server 8765` desde la raíz
- [x] T002 [P] Cargar los datos de prueba de `specs/001-editar-enlace/quickstart.md` y confirmar la línea base: no existe ninguna acción de edición y la consola está limpia

---

## Phase 2: Foundational (bloqueante para todas las historias)

**Purpose**: Hoja de edición, estado y estilos que las tres historias comparten.

**⚠️ CRITICAL**: ninguna historia puede completarse sin esta fase.

- [x] T003 Añadir en el `<style>` de `tucklink_estilo_apple_ios.html` el keyframe `iosSheetDown` y la clase `.animate-ios-sheet-out` (0.22 s, `cubic-bezier(0.32,0.72,0,1)`), desactivada dentro de `@media (prefers-reduced-motion: reduce)`
- [x] T004 Añadir en `tucklink_estilo_apple_ios.html` el bloque `#editLinkModal` con `role="dialog"`, `aria-modal="true"`, `aria-labelledby="editLinkHeading"`: overlay, hoja inferior `rounded-t-[24px]`, tirador, cabecera "Editar enlace", URL de referencia truncada, `<input id="editTitleInput" maxlength="80">`, botón "Usar dominio", contenedor `#editTopicSelector`, y acciones Cancelar / Guardar (clases `ios-glass`, colores iOS claro/oscuro)
- [x] T005 Añadir en el `<script>` de `tucklink_estilo_apple_ios.html` el estado `editingLinkId`, `editingTopicId`, `lastFocusedElement` y las funciones `openEditModal(id)`, `closeEditModal()`, `renderEditTopicSelector()`, `setEditTopic(topicId)`, `saveEditLink(event)`, `useDomainTitle()`; `saveEditLink` MUST persistir `title` y `topicId` según `specs/001-editar-enlace/data-model.md` (`Enlace.title`, `Enlace.topicId`) y las reglas de `specs/001-editar-enlace/contracts/storage.md`
- [x] T006 Añadir `role="status"` y `aria-live="polite"` al `#toast` existente de `tucklink_estilo_apple_ios.html`

**Checkpoint**: la hoja existe y se abre/cierra por consola (`openEditModal('link_1')`), todavía sin botón en la fila.

---

## Phase 3: User Story 1 - Renombrar el título (Priority: P1) 🎯 MVP

**Goal**: cada enlace tiene un lápiz que abre la hoja con su título actual y permite guardar un nombre propio.

**Independent Test**: renombrar uno de dos enlaces del mismo dominio, recargar y comprobar que conserva el nombre nuevo y el otro sigue mostrando el dominio (escenario S1 de `quickstart.md`).

### Implementation for User Story 1

- [x] T007 [US1] En `createLinkRowHtml` de `tucklink_estilo_apple_ios.html`, añadir antes del botón de copiar un botón lápiz con `aria-label="Editar enlace"`, `data-edit-link="<id escapado>"` y el mismo tamaño/estilo `ios-press` que las acciones existentes
- [x] T008 [US1] Registrar en `tucklink_estilo_apple_ios.html` un único listener delegado en `#linksContainer` que detecte `closest('[data-edit-link]')` y llame a `openEditModal(id)` (sin interpolar ids en `onclick`)
- [x] T009 [US1] Implementar `openEditModal` para cargar el título vigente (`link.title || getDomain(link.url)`) en `#editTitleInput`, fijar `editingTopicId`, guardar `lastFocusedElement` y enfocar el input tras la animación
- [x] T010 [US1] Implementar en `saveEditLink` la validación de `Enlace.title` de `specs/001-editar-enlace/data-model.md`: `trim()`, máximo 80, y `getDomain(link.url)` si queda vacío; luego `saveToStorage()`, `renderLinks()`, `closeEditModal()` y `showToast('Enlace actualizado')`
- [x] T011 [US1] Cerrar la hoja sin cambios con Cancelar, `Escape` o clic en el overlay, y restaurar el foco en el lápiz de origen
- [x] T012 [US1] Añadir en `tucklink_estilo_apple_ios.html` la trampa de foco (Tab/Shift+Tab ciclando entre enfocables de `#editLinkModal`)
- [x] T013 [US1] Verificar S1, S4, S5, S6 y S8 de `specs/001-editar-enlace/quickstart.md` en localhost; corregir hasta que pasen sin errores de consola

**Checkpoint**: US1 funcional y demostrable por sí sola (renombrar, cancelar, persistir).

---

## Phase 4: User Story 2 - Mover de tema (Priority: P2)

**Goal**: la misma hoja permite cambiar el tema del enlace y la lista y los contadores se actualizan.

**Independent Test**: mover un enlace de "General" a "Trabajo", comprobar contadores y persistencia (escenario S2 de `quickstart.md`).

### Implementation for User Story 2

- [x] T014 [US2] Implementar `renderEditTopicSelector` y `setEditTopic` en `tucklink_estilo_apple_ios.html` con píldoras emoji + nombre, estado seleccionado y `aria-pressed`, reutilizando el lenguaje visual de `#quickTopicSelector`
- [x] T015 [US2] Extender `saveEditLink` para asignar `Enlace.topicId` según `specs/001-editar-enlace/data-model.md`: si `editingTopicId` no existe en `topics`, conservar el tema actual; luego `saveToStorage()`, `renderTopicsBar()`, `renderLinks()`
- [x] T016 [US2] Verificar S2 de `specs/001-editar-enlace/quickstart.md`, incluyendo el caso de lista filtrada por el tema de origen

**Checkpoint**: US1 y US2 funcionan de forma independiente.

---

## Phase 5: User Story 3 - Volver al dominio (Priority: P3)

**Goal**: recuperar el nombre sugerido sin escribirlo a mano.

**Independent Test**: renombrar, abrir la edición, pulsar "Usar dominio" y guardar; la fila vuelve al dominio (escenario S3 de `quickstart.md`).

### Implementation for User Story 3

- [x] T017 [US3] Implementar `useDomainTitle()` en `tucklink_estilo_apple_ios.html` para rellenar `#editTitleInput` con `getDomain(link.url)` del enlace en edición y enfocar el campo
- [x] T018 [US3] Verificar S3 de `specs/001-editar-enlace/quickstart.md`, incluyendo vaciar el campo y escribir solo espacios

**Checkpoint**: las tres historias funcionan de forma independiente.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: cierre de calidad, offline y verificación completa.

- [x] T019 Incrementar `VERSION` en `sw.js` de `tucklink-v1` a `tucklink-v2`
- [x] T020 [P] Verificar en `tucklink_estilo_apple_ios.html` el layout a 320 px con tres acciones por fila, modo oscuro y `prefers-reduced-motion: reduce` (S10)
- [x] T021 [P] Verificar S7 (restaurar respaldo antiguo y nuevo) y S9 (edición sin conexión) de `specs/001-editar-enlace/quickstart.md`
- [x] T022 Ejecutar todos los escenarios S1–S10 de `specs/001-editar-enlace/quickstart.md` y registrar el resultado en el commit
- [x] T023 Revisar `git diff` para confirmar que solo cambiaron `tucklink_estilo_apple_ios.html` y `sw.js`, y commitear `feat: editar titulo y tema de un enlace`

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: sin dependencias.
- **Foundational (Phase 2)**: depende de Setup; bloquea las tres historias.
- **User Stories (Phase 3–5)**: dependen de Foundational. US1 debe ir primero; US2 y US3 pueden ir después en cualquier orden.
- **Polish (Phase 6)**: depende de las historias que se quieran entregar.

### User Story Dependencies

- **US1 (P1)**: independiente; entrega el MVP.
- **US2 (P2)**: reutiliza la hoja de Foundational y extiende `saveEditLink` de US1.
- **US3 (P3)**: reutiliza la hoja; solo añade el botón que rellena el campo.

### Within Each User Story

- Markup y estado antes de handlers.
- Handler de guardado antes de la verificación en navegador.
- Verificación al cerrar cada historia (checkpoint).

### Parallel Opportunities

- T001 y T002 en paralelo.
- T020 y T021 en paralelo (comprobaciones independientes).
- El resto toca el mismo archivo y debe ir en secuencia.

---

## Parallel Example: Phase 6

```text
Tarea T020: verificar 320 px, modo oscuro y movimiento reducido
Tarea T021: verificar respaldo e interfaz sin conexión
```

---

## Implementation Strategy

### MVP First (User Story 1)

1. Completar Phase 1 y Phase 2.
2. Completar Phase 3 (US1).
3. **PARAR y VALIDAR** con S1, S4, S5, S6 y S8.
4. Demo/commit si está listo.

### Incremental Delivery

1. Setup + Foundational → hoja disponible.
2. US1 → renombrar (MVP).
3. US2 → mover de tema.
4. US3 → volver al dominio.
5. Polish → SW, offline, viewports y verificación completa.

---

## Notes

- [P] = archivo distinto y sin dependencias; casi todo el trabajo cae en un solo HTML.
- La verificación se hace contra `quickstart.md`; no se añade runner de tests en esta feature (principio I).
- Commit por fase lógica, no por archivo.
- Cualquier desviación del contrato de `contracts/storage.md` es un fallo bloqueante.
