# TuckLink — app nativa para iOS

App de enlaces personales, 100 % nativa en SwiftUI (sin WebView), con datos locales y respaldo JSON compatible con la versión web.

## Estructura

- `TuckLink/` — código SwiftUI (modelos, almacenamiento JSON, pantallas).
- `project.yml` — definición del proyecto para [XcodeGen](https://github.com/yonaskolb/XcodeGen).
- `.github/workflows/ios.yml` — compila en macOS y publica un `.ipa` sin firmar como artefacto.

## Compilar en la nube

1. Sube el repositorio a GitHub (público para usar minutos macOS gratis).
2. Abre **Actions → iOS Build → Run workflow**.
3. Al terminar, descarga el artefacto **TuckLink-unsigned** y descomprime `TuckLink.ipa`.

No se necesitan certificados ni secretos: el IPA sale sin firmar.

## Instalar en el iPhone con Xtool

1. Conecta el iPhone por USB (Windows) y confía en el equipo.
2. Abre Xtool e inicia sesión con tu Apple ID gratuito.
3. Arrastra `TuckLink.ipa`, elige tu dispositivo y firma/instala.
4. En el iPhone: **Ajustes → General → VPN y gestión de dispositivos** → confía en el perfil.
5. Activa **Ajustes → Privacidad y seguridad → Modo de desarrollador** y reinicia.

Con una cuenta gratuita la firma dura 7 días; vuelve a firmar con Xtool cuando caduque.

## Migrar los datos de la PWA

1. En la app web: **Ajustes → Respaldo → Exportar**.
2. En la app nativa: **Ajustes → Importar respaldo** y elige el `.json`.

El formato es `{ app, exportedAt, topics, links }`; los enlaces y temas se reemplazan por los del archivo.

## Desarrollo local (macOS)

```bash
cd ios
xcodegen generate
open TuckLink.xcodeproj
```

Requiere Xcode 15 o superior. El objetivo de despliegue es iOS 15.
