# Feature Specification: Editar enlace (título y tema)

**Feature Branch**: `001-editar-enlace`

**Created**: 2026-12-03

**Status**: Draft

**Input**: User description: "Poder editar un enlace guardado: cambiar el título visible (hoy es el dominio) y moverlo a otro tema."

## User Scenarios & Testing *(mandatory)*

### User Story 1 - Renombrar el título de un enlace (Priority: P1)

Como persona que guarda enlaces, quiero ponerle un nombre propio a un enlace guardado para reconocerlo de un vistazo, en lugar de ver solo el dominio.

**Why this priority**: Es el vacío funcional más visible. Hoy todos los enlaces de un mismo sitio se ven idénticos ("youtube.com", "youtube.com", "youtube.com"), lo que obliga a abrirlos para saber cuál es cuál. Renombrar aporta valor por sí solo, sin depender de nada más.

**Independent Test**: Guardar dos enlaces del mismo dominio, renombrar uno, recargar la app y comprobar que el título nuevo se mantiene y el otro sigue mostrando el dominio.

**Acceptance Scenarios**:

1. **Given** un enlace guardado, **When** la persona elige editarlo, **Then** se muestra un formulario con el título actual ya escrito y el tema actual seleccionado.
2. **Given** el formulario de edición abierto con un título nuevo, **When** la persona guarda, **Then** la lista muestra el título nuevo de inmediato, sin recargar la página.
3. **Given** un enlace ya renombrado, **When** la persona cierra y vuelve a abrir la app, **Then** el título renombrado sigue visible.
4. **Given** el formulario abierto, **When** la persona cancela sin guardar, **Then** el título original permanece intacto.

---

### User Story 2 - Mover un enlace a otro tema (Priority: P2)

Como persona que organiza enlaces por tema, quiero cambiar el tema de un enlace ya guardado para corregir una clasificación equivocada sin tener que borrarlo y volver a guardarlo.

**Why this priority**: Evita la única alternativa actual (borrar y recrear), que pierde la fecha original y obliga a repetir pasos. Es independiente del renombrado: se puede entregar y probar por separado.

**Independent Test**: Guardar un enlace en "General", moverlo a "Trabajo", comprobar que aparece en Trabajo, que los contadores de ambos temas cambian y que el cambio sobrevive a una recarga.

**Acceptance Scenarios**:

1. **Given** un enlace en un tema, **When** la persona elige otro tema y guarda, **Then** el enlace aparece bajo el tema nuevo y deja de aparecer bajo el anterior.
2. **Given** la lista filtrada por un tema, **When** se mueve un enlace fuera de ese tema, **Then** el enlace desaparece de la vista filtrada y los contadores se actualizan.
3. **Given** un enlace movido de tema, **When** la persona exporta un respaldo y lo restaura, **Then** el enlace conserva el tema nuevo.

---

### User Story 3 - Restaurar el nombre sugerido (Priority: P3)

Como persona que renombró un enlace por error, quiero poder volver al nombre sugerido (el dominio) sin escribirlo a mano.

**Why this priority**: Mejora la recuperación de errores, pero el renombrado y el cambio de tema ya son útiles sin esto.

**Independent Test**: Renombrar un enlace, abrir su edición, usar la opción de volver al dominio y comprobar que el título vuelve a ser el dominio.

**Acceptance Scenarios**:

1. **Given** un enlace renombrado, **When** la persona vacía el título y guarda, **Then** el enlace vuelve a mostrar el dominio.

---

### Edge Cases

- Título vacío o compuesto solo por espacios: se usa el dominio como título.
- Título con caracteres especiales o etiquetas tipo HTML: se muestran como texto literal, nunca se ejecutan.
- Título muy largo: se limita la entrada a un máximo razonable y la lista lo recorta visualmente.
- El enlace tenía un tema que ya no existe: se muestra y se asigna un tema válido al editar.
- La persona cancela con Escape, con el botón Cancelar o tocando fuera de la hoja: no se guarda nada.
- Se intenta editar un enlace que ya fue eliminado: la edición se descarta sin errores visibles.
- Solo puede haber una edición abierta a la vez.
- La app está sin conexión: editar, guardar y mover siguen funcionando.
- Un respaldo antiguo cuyos enlaces nunca fueron renombrados se restaura sin cambios.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: Cada enlace de la lista MUST ofrecer una acción "Editar" identificable y accesible.
- **FR-002**: La edición MUST mostrar el título vigente del enlace y su tema actual ya seleccionados.
- **FR-003**: Al guardar un título no vacío, el sistema MUST actualizar el título visible de inmediato, sin recargar la página.
- **FR-004**: Si el título queda vacío o solo con espacios, el sistema MUST usar el dominio del enlace como título.
- **FR-005**: El sistema MUST recortar los espacios sobrantes al inicio y al final del título.
- **FR-006**: El sistema MUST limitar la longitud del título a un máximo de 80 caracteres.
- **FR-007**: Al cambiar el tema, el sistema MUST actualizar la fila, los contadores por tema y cualquier filtro activo.
- **FR-008**: Cancelar la edición (botón, Escape o toque fuera) MUST dejar el enlace sin cambios.
- **FR-009**: Los títulos y temas editados MUST persistir entre recargas y reaperturas de la app.
- **FR-010**: Exportar y restaurar un respaldo MUST conservar los títulos y temas editados, y MUST aceptar respaldos creados antes de esta función.
- **FR-011**: La edición MUST funcionar completamente sin conexión a la red.
- **FR-012**: El flujo de edición MUST ser operable solo con teclado y comprensible con lector de pantalla; al abrir, el foco MUST ir al campo de título; al cerrar, MUST volver a la acción que lo abrió.
- **FR-013**: El sistema MUST impedir más de una edición simultánea.

### Key Entities

- **Enlace**: elemento guardado. Atributos relevantes: título visible (editable), dirección de destino, tema al que pertenece y fecha de guardado (no modificable por esta función).
- **Tema**: categoría a la que se asignan enlaces. Atributos relevantes: nombre, símbolo y un identificador estable.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-001**: Una persona puede renombrar un enlace en 3 acciones o menos desde la lista principal.
- **SC-002**: El 100 % de los títulos y temas editados siguen aplicados tras cerrar y volver a abrir la app.
- **SC-003**: El 100 % de los respaldos generados antes de esta función se restauran sin errores ni pérdida de datos.
- **SC-004**: Una persona puede completar el flujo de renombrar y mover usando únicamente el teclado.
- **SC-005**: La lista refleja el cambio de título o de tema en menos de 1 segundo, sin recargar la página.
- **SC-006**: Ninguna edición deja la pantalla en un estado inconsistente ni muestra mensajes de error a la persona usuaria.

## Assumptions

- El título es texto plano: no admite formato, enlaces ni HTML.
- El tema actual de un enlace siempre existe entre los temas disponibles; si no, se ofrece uno válido al editar.
- No se edita la dirección (URL) en esta versión.
- No hay historial ni deshacer: la única forma de revertir es volver a editar o cancelar antes de guardar.
- Un enlace pertenece a un solo tema.
- El título es opcional para la persona: el dominio sigue siendo el valor por defecto.
- Los datos viven solo en el dispositivo; no hay cuentas ni sincronización.
