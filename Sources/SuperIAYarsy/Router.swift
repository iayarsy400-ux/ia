import Foundation
import URLRouting

public enum AppRoute: Equatable, Hashable, Sendable {
    case home
    case task(UUID)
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
        }
    }
}

public let appRouter = AppRouter()
