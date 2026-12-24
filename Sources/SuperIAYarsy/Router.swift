import Foundation
import URLRouting

public enum AppRoute: Equatable, Hashable, Sendable {
    case home
    case task(UUID)
    case hud
}

public struct AppRouter: ParserPrinter {
    public init() {}

    public var body: some Router<AppRoute> {
        OneOf {
            Route(.case(AppRoute.home)) {
                Path { "home" }
            }
            Route(.case(AppRoute.task)) {
                Path {
                    "tasks"
                    UUID.parser()
                }
            }
            Route(.case(AppRoute.hud)) {
                Path { "hud" }
            }
        }
    }
}

public let appRouter = AppRouter()
