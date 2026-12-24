import SwiftUI
import ComposableArchitecture

public struct MainView: View {
    public let store: StoreOf<AppFeature>
    @State private var path: [AppRoute] = []

    public init(
        store: StoreOf<AppFeature> = Store(initialState: AppFeature.State()) {
            AppFeature()
        }
    ) {
        self.store = store
    }

    public var body: some View {
        WithPerceptionTracking {
            NavigationStack(path: $path) {
                VStack(spacing: 16) {
                    Button("Abrir HUD Multi-Agente") {
                        path.append(.hud)
                    }
                    .buttonStyle(.borderedProminent)

                    Button("Ir a Home") {
                        path.append(.home)
                    }
                    .buttonStyle(.bordered)

                    Button("Ver Tarea") {
                        let taskID = store.tasks.first?.id ?? UUID()
                        path.append(.task(taskID))
                    }
                    .buttonStyle(.bordered)
                }
                .padding()
                .navigationTitle("Gestión de Tareas")
                .navigationDestination(for: AppRoute.self) { route in
                    switch route {
                    case .home:
                        ContentView(store: store)
                    case let .task(id):
                        TaskDetailView(task: store.tasks[id: id], fallbackID: id)
                    case .hud:
                        MultiAgentHUDView(store: store)
                    }
                }
                .onOpenURL { url in
                    if let route = try? appRouter.match(url: url) {
                        path.append(route)
                    }
                }
            }
        }
    }
}

private struct TaskDetailView: View {
    let task: TaskItem?
    let fallbackID: UUID

    var body: some View {
        VStack(spacing: 12) {
            if let task {
                Text(task.description)
                    .font(.title2)
                    .bold()
                Text("ID: \(task.id.uuidString)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                Text("Tarea no encontrada")
                    .font(.title3)
                Text("ID: \(fallbackID.uuidString)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .navigationTitle("Detalle de Tarea")
    }
}
