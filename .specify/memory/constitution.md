# Constitución de Links (TuckLink)

Aplicación PWA de una sola página para guardar y organizar enlaces por tema, con interfaz estilo iOS.

## Principios fundamentales

### I. Vanilla y sin build

La app es un único HTML con CSS/JS embebidos, más `manifest.json`, `sw.js` e iconos. No se introducen bundlers, frameworks, transpiladores ni pasos de compilación. Toda dependencia nueva debe justificarse en el plan y, por defecto, se resuelve con la plataforma web nativa. Si una librería externa se usa, debe cargarse de forma tolerante a fallos: si no carga, la app sigue siendo funcional.

### II. Compatibilidad de datos y respaldo (NO NEGOCIABLE)

Las claves `tucklink_items_v1` y `tucklink_topics_v1` de `localStorage` y el formato del respaldo JSON (`{ app, exportedAt, topics, links }`) son un contrato público. No se renombran ni se cambia su forma sin una migración que lea datos existentes y una ruta de vuelta. Los respaldos antiguos deben seguir restaurándose. Todo cambio de esquema incluye prueba de importar un respaldo previo y de exportar/importar en ida y vuelta.

### III. Fidelidad a las Human Interface Guidelines de Apple

La interfaz imita iOS de forma deliberada: tipografía del sistema, `ios-glass`, hojas modales que suben desde abajo, listas agrupadas, springs de Apple y toasts tipo Dynamic Island. Se mantienen las convenciones existentes y los tokens de color (`#007AFF`, `#F2F2F7`, `#1C1C1E`, etc.). Se respeta `prefers-reduced-motion: reduce` desactivando animaciones, y el resultado debe verse correcto en modo claro y oscuro.

### IV. Accesibilidad WCAG 2.2 AA

Todo control es accesible por teclado y tiene nombre accesible (`aria-label` en botones con solo icono). Los modales declaran `aria-modal`, atrapan el foco y lo devuelven al elemento que los abrió; `Escape` cierra. Los mensajes de estado (toast) se anuncian con `aria-live`. El contraste de texto cumple AA y ningún estado depende solo del color.

### V. Offline real y versionado del service worker

`sw.js` precachea el shell y las dependencias remotas necesarias. Cada cambio que altere HTML, manifest, iconos o dependencias precacheadas incrementa `VERSION` en `sw.js` en el mismo commit. El registro del service worker solo ocurre en HTTPS o localhost. Ningún cambio puede dejar la app inutilizable sin red.

### VI. Seguridad en el renderizado

Todo dato de usuario (títulos, nombres de tema, URLs) se escapa con `escapeHtml` antes de entrar al DOM. No se interpola texto de usuario en atributos inline (`onclick`, `href`) salvo identificadores generados por la app (`link_*`, `topic_*`). Las URLs externas se abren con `rel="noopener noreferrer"`.

### VII. Verificación en navegador real

Ningún cambio se considera terminado sin probarlo en un navegador: flujo principal, recarga (persistencia), modo oscuro, viewport de 320px y 390px, y `prefers-reduced-motion`. Cuando aplique, se usa Playwright para comprobar DOM, consola y red. No se aceptan "funciona en teoría".

## Restricciones adicionales

- **Stack fijo**: HTML + Tailwind (CDN) + Motion (CDN) + Service Worker. Sin backend, sin cuentas, sin sincronización remota. Los datos viven en el dispositivo.
- **Idioma**: interfaz y textos en español (`es`), fechas y horas con locale `es-CO`.
- **Plataforma objetivo**: Safari iOS instalada como PWA y navegadores de escritorio modernos.
- **Sin telemetría** ni recursos de terceros más allá de Tailwind, Motion y el servicio de favicons de Google (ya en uso).
- **Tamaño**: se prefiere claridad sobre abstracción; si una función supera ~60 líneas o el HTML se vuelve difícil de seguir, se justifica en el plan.

## Flujo de desarrollo

1. Especificación → plan → tareas → implementación → convergencia, con revisión humana entre fases.
2. Commits atómicos y en español; el baseline y los artefactos de Spec Kit se versionan.
3. Cada feature documenta sus criterios de aceptación y cómo se verificaron.
4. Antes de cerrar: consola sin errores, sin regresiones en guardar/borrar/filtrar/respaldar y `VERSION` actualizada si aplica.

## Gobernanza

Esta constitución prevalece sobre prácticas por defecto y sobre la plantilla de Spec Kit. Las enmiendas se documentan en este archivo, actualizan la versión y la fecha, y requieren justificación explícita. Toda revisión verifica el cumplimiento de los principios I–VII; una violación debe corregirse o registrarse como excepción aprobada en el plan de la feature.

**Version**: 1.0.0 | **Ratified**: 2026-12-03 | **Last Amended**: 2026-12-03
