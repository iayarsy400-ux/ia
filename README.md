# SuperIAYarsy

Paquete de Swift para iOS (SwiftUI + TCA + URLRouting + SwiftyBeaver + SuperwallKit) organizado con la estructura estándar de Swift Package Manager.

## Requisitos
- macOS con Xcode 15 o superior (Swift 5.9+)
- iOS 16+

## Estructura del paquete
```text
.
├── Package.swift
├── Sources/
│   └── SuperIAYarsy/
│       ├── Task.swift                 # Modelo TaskItem y TaskManager
│       ├── AppState.swift             # Reducer TCA (AppFeature)
│       ├── ContentView.swift          # Lista de tareas conectada a AppFeature
│       ├── MainView.swift             # Navegación con NavigationStack y deep links
│       ├── Router.swift               # Rutas (AppRoute) y parser AppRouter
│       ├── ConcurrentTasks.swift      # Ejemplo asíncrono con Clock inyectable
│       ├── Logging.swift              # TaskLogger con SwiftyBeaver y CustomDump
│       ├── MonetizationManager.swift  # Integración con SuperwallKit 4.x
│       ├── GoogleAIClient.swift       # Cliente REST de Google AI / Gemini (x-goog-api-key)
│       ├── MultiAgentHUD.swift        # Modelos, catálogo y enrutador multi-agente
│       └── MultiAgentHUDView.swift    # Interfaz SwiftUI HUD multi-agente (ruta /hud)
└── Tests/
    └── SuperIAYarsyTests/
        └── SuperIAYarsyTests.swift    # Pruebas unitarias base
```

## Interfaz Multi-Agente (`MultiAgentHUDView`)
Accesible desde el botón **Abrir HUD Multi-Agente** en `MainView` (o mediante el deep link `/hud`):
- Reúne los 4 paneles inspirados en la arquitectura WxO: **01 Interacción** (Chat y Voz alternable con onda animada), **02 Orquestación** (núcleo orbital `IA YARSY`, Conocimiento, Reglas y Registro), **03 Colaboración** (puente `Agente Ex` `mcp-proxy` ↔ `Servidor MCP`, y agentes X/Y/Z) y **04 Catálogo** de herramientas.
- Incluye **inspector de nodo**, **comandos rápidos**, consola de eventos y un selector **Simulación / Gemini real** que conecta con `AppFeature.runAICommand(_:)` usando `@Dependency(\.googleAI)`.

## Uso de la API de Google AI (Gemini)
`GoogleAIClient` soporta tanto **Google AI Studio** (`.aiStudio`, `generativelanguage.googleapis.com`) como **Vertex AI en modo Express** (`.vertexExpress`, `aiplatform.googleapis.com`) o un **proxy propio** (`.custom(baseURL:)`), enviando la clave mediante la cabecera `x-goog-api-key` (compatible con las claves `AQ.`).

### Integrado en la app (`AppFeature` + `ContentView` + `MultiAgentHUDView`)
`AppFeature` incluye la dependencia inyectable `@Dependency(\.googleAI)` (`GoogleAIDependency`) conectada a la pantalla de tareas y al HUD multi-agente:
- **Resumir con IA:** envía tu lista actual de tareas a Gemini y muestra un resumen con sugerencia de prioridad.
- **Sugerir con IA:** toma la meta que escribas en el campo de texto, pide 3 tareas accionables a Gemini y las agrega automáticamente a tu lista.
- **Consola del HUD (`runAICommand`):** envía órdenes con el contexto de tus tareas actuales cuando activas **Gemini real**.

```swift
// Uso directo opcional (lee la clave desde la variable de entorno GEMINI_API_KEY)
let client = try GoogleAIClient.fromEnvironment()
let response = try await client.generateText(
    prompt: "Resume mis tareas pendientes",
    systemInstruction: "Responde de forma breve en español."
)
```

> **Seguridad:** Nunca guardes ni subas claves reales de Google AI en el repositorio. Para desarrollo en Xcode, configura `GEMINI_API_KEY` en el esquema de ejecución (*Edit Scheme → Run → Arguments → Environment Variables*) o en un archivo local ignorado por `.gitignore` (`Secrets.xcconfig` / `.env`). En producción para iOS, usa un backend proxy o autenticación segura en lugar de incrustar la clave dentro del binario de la app.

## Cambios y correcciones aplicadas
- **Interfaz Multi-Agente HUD:** Se añadieron `MultiAgentHUD.swift` y `MultiAgentHUDView.swift` con la ruta `/hud` en `AppRouter` y navegación desde `MainView`.
- **Integración en `AppFeature` y `ContentView`:** Se añadió `GoogleAIDependency` (`@Dependency(\.googleAI)`) y los botones **Resumir con IA** y **Sugerir con IA**, con indicador de carga y mensajes de respuesta/error descartables.
- **Cliente Google AI (Gemini):** Se añadió `GoogleAIClient.swift` usando `Foundation` (sin dependencias extra), con `GoogleAIConfiguration.fromEnvironment()`, redacción automática de la clave en logs (`[REDACTED]`), soporte para `.aiStudio` / `.vertexExpress` / `.custom(baseURL:)` y cabecera `x-goog-api-key` compatible con claves `AQ.`.
- **Estructura SwiftPM:** Los archivos se movieron a `Sources/SuperIAYarsy/` y se añadió `Tests/SuperIAYarsyTests/`.
- **Conflicto de `Task` resuelto:** Se eliminó la definición duplicada de `struct Task` en `Logging.swift` y se renombró a `TaskItem` (`Identifiable`, `Equatable`, `Hashable`, `Sendable`) para evitar chocar con `_Concurrency.Task`.
- **Importaciones y código suelto:** Se agregaron los `import Foundation` faltantes y se eliminó el código ejecutable en el ámbito global de `Logging.swift` y `MonetizationManager.swift`.
- **TCA actualizado:** `AppState.swift` migró a `@Reducer` / `@ObservableState` (`AppFeature`) con `@Dependency(\.uuid)` para pruebas deterministas; `ContentView.swift` usa `WithPerceptionTracking` para compatibilidad con iOS 16+.
- **Navegación y rutas:** `AppRouter` ahora separa `AppRoute` (sin ocultar `URLRouting.Route`), conforma a `ParserPrinter` y se integra en `MainView` con `NavigationStack`, `navigationDestination` y `onOpenURL`.
- **Concurrencia:** `ConcurrentTasks.executeTasks(count:delay:)` ahora devuelve `[Int]` ordenado y recibe un `any Clock<Duration>` inyectable.
- **Monetización:** `Package.swift` apunta al repositorio oficial `superwall/Superwall-iOS` (`4.0.0+`), y `MonetizationManager` usa `Superwall.configure(apiKey:)` y `Superwall.shared.register(placement:feature:)` en lugar de `keyWindow` y `presentPaywall(from:)`.
- **Dependencias limpiadas:** Se actualizaron las versiones a una base coherente con Swift 5.9+ / iOS 16+ y se quitaron dependencias sin uso (`swift-syntax`, `swift-protobuf`, `swiftui-navigation`). `SnapshotTesting` quedó solo en el target de pruebas.

## Cómo abrir y probar en Xcode
1. Abre `Package.swift` en Xcode (o ejecuta `open Package.swift` en macOS).
2. Espera a que Xcode resuelva las dependencias de Swift Package Manager.
3. Selecciona un simulador de iOS 16+ y presiona `⌘U` para ejecutar las pruebas de `SuperIAYarsyTests`.

> **Nota de seguridad:** Configura `MonetizationManager.shared.configure(apiKey:)` y `GoogleAIClient` en tiempo de ejecución leyendo tus claves desde configuración segura; no guardes claves reales en el repositorio.