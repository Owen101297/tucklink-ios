# Phase 0: Research — Editar enlace

Todas las incógnitas del contexto técnico quedaron resueltas con la spec, la constitución y la respuesta del usuario sobre el acceso a la edición. No quedan `NEEDS CLARIFICATION`.

## D-001 · Acceso a la edición

- **Decisión**: botón de lápiz en cada fila, gestionado por delegación de eventos desde `#linksContainer`.
- **Razón**: es descubrible, funciona con teclado y no altera el gesto principal (tocar la fila abre el enlace). La delegación evita interpolar identificadores en atributos inline, cumpliendo el principio VI incluso con respaldos importados.
- **Alternativas descartadas**: tocar el título (cambia el comportamiento actual y necesita otro icono para abrir el enlace); mantener presionada la fila (poco descubrible y sin equivalente claro en escritorio).

## D-002 · Patrón visual de la hoja

- **Decisión**: reutilizar el patrón de `#backupModal` (overlay, hoja inferior, tirador, grupos estilo Ajustes) con animación CSS de entrada existente y una de salida nueva.
- **Razón**: coherencia con iOS y con el código existente; no depende del CDN de Motion, que es opcional y puede fallar sin romper la app.
- **Alternativas descartadas**: edición inline en la fila (rompe la altura y el agrupado por fecha); pantalla completa (excesiva para dos campos); envolver otra función en el bloque de Motion (añade acoplamiento y un modo de fallo).

## D-003 · Dónde guardar el título

- **Decisión**: usar el campo `title` que ya existe en cada enlace.
- **Razón**: no requiere migración, el respaldo ya lo incluye y los enlaces antiguos funcionan igual (su `title` es el dominio).
- **Alternativas descartadas**: campo nuevo `displayTitle` (duplica estado y complica la compatibilidad); recalcular el título desde la URL al vuelo (impide renombrar).

## D-004 · Reglas del título

- **Decisión**: `trim()`, máximo 80 caracteres y, si queda vacío, `getDomain(url)`.
- **Razón**: el dominio es el valor por defecto actual, así que "vaciar" equivale a "volver al original" (cubre US3 sin UI extra). 80 caracteres caben en la fila con truncado visual sin dominar la lista.
- **Alternativas descartadas**: obligar a escribir un título (fricción innecesaria); permitir longitud ilimitada (rompe el layout y el truncado pierde sentido).

## D-005 · Foco, teclado y lector de pantalla

- **Decisión**: `role="dialog"`, `aria-modal`, `aria-labelledby`, foco inicial en el input, trampa de Tab local, `Escape` para cerrar y restauración del foco al botón de origen. `role="status" aria-live="polite"` en el toast.
- **Razón**: cumple WCAG 2.2 AA sin librerías; 40 líneas de JS como máximo.
- **Alternativas descartadas**: `<dialog>` nativo (su `showModal()` atrapa el foco, pero cambia el modelo de capas y las animaciones actuales); librería de focus-trap (viola el principio I).

## D-006 · Persistencia y compatibilidad

- **Decisión**: mantener claves `tucklink_items_v1` / `tucklink_topics_v1` y el JSON de respaldo sin cambios; solo mutar `title` y `topicId`.
- **Razón**: principio II (no negociable). Los respaldos previos se restauran sin transformación.
- **Alternativas descartadas**: versionar las claves a `_v2` (migración sin beneficio); añadir un campo `updatedAt` (útil, pero no lo pide la spec y amplía el contrato).

## D-007 · Verificación

- **Decisión**: escenarios en `quickstart.md` ejecutables con Playwright (servir en `localhost`) más comprobaciones manuales en 320 px, modo oscuro y movimiento reducido.
- **Razón**: el repo no tiene runner de tests; el service worker solo se registra en HTTPS/localhost. Playwright permite comprobar DOM, consola y persistencia tras recarga.
- **Alternativas descartadas**: montar Vitest/Playwright Test como suite (implica build/tooling y choca con el principio I en esta etapa; puede proponerse como feature aparte).
