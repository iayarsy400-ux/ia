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
│       └── MonetizationManager.swift  # Integración con SuperwallKit 4.x
└── Tests/
    └── SuperIAYarsyTests/
        └── SuperIAYarsyTests.swift    # Pruebas unitarias base
```

## Cambios y correcciones aplicadas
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

> **Nota de seguridad:** Configura `MonetizationManager.shared.configure(apiKey:)` en tiempo de ejecución leyendo tu clave pública de Superwall desde configuración segura; no guardes claves reales en el repositorio.