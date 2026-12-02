# Apolo Arcade (iOS)

App para iPhone y iPad con juegos que se juegan dentro de la app, y con la opción de agregar más juegos.

## Qué trae

- **4 juegos incluidos** que funcionan sin internet: Serpiente Neón, Rompe Bloques, Salto Apolo y Memoria Cósmica.
- **Agregar juegos** con el botón **+**:
  - **Enlace web**: pega el enlace de un juego HTML5. Se juega dentro de la app y necesita internet.
  - **Archivo HTML**: importa un juego de un solo archivo `.html` desde la app Archivos. Se guarda dentro de la app y funciona sin internet.
- Cambiar el nombre, el emoji y el color de cualquier juego (mantén pulsada la tarjeta y toca **Editar**).
- Eliminar los juegos que agregaste. Los juegos incluidos no se pueden eliminar.
- No deja agregar el mismo juego dos veces (mismo nombre o mismo enlace).
- Buscador y diseño adaptado para iPhone y iPad.

## Descargar el .ipa

Cada cambio en `ios-arcade/` se compila solo con GitHub Actions en una Mac (archivo `.github/workflows/ios-arcade.yml`). La última versión se publica en Releases:

https://github.com/davidpupa800-prog/remote-touch-ultra/releases/tag/apolo-arcade-latest

## Instalarlo en el iPhone o iPad

El `.ipa` **no está firmado**, así que hay que firmarlo al instalarlo con una de estas herramientas:

- **Sideloadly** o **AltStore** (desde una computadora, con tu Apple ID). Con un Apple ID gratis la app caduca a los 7 días y hay que volver a instalarla.
- **Esign**, **Scarlet** o similares (directamente en el iPhone, con tu propio certificado).
- **TrollStore**, si tu versión de iOS lo permite (no caduca).

## Estructura

- `ApoloArcade/`: código SwiftUI de la app.
- `ApoloArcade/Games/`: juegos incluidos (HTML5, un archivo por juego).
- `project.yml`: definición del proyecto para [XcodeGen](https://github.com/yonaskolb/XcodeGen). El `.xcodeproj` se genera al compilar.

Para compilar en una Mac: `brew install xcodegen && xcodegen generate` y abre `ApoloArcade.xcodeproj` en Xcode.
