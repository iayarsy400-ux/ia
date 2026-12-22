import SwiftUI
import ComposableArchitecture

public struct ContentView: View {
    public let store: StoreOf<AppFeature>
    @State private var newTaskDescription = ""

    public init(store: StoreOf<AppFeature>) {
        self.store = store
    }

    public var body: some View {
        WithPerceptionTracking {
            VStack(spacing: 12) {
                HStack {
                    TextField("Nueva tarea...", text: $newTaskDescription)
                        .textFieldStyle(.roundedBorder)

                    Button("Agregar") {
                        let description = newTaskDescription.isEmpty ? "Nueva tarea" : newTaskDescription
                        store.send(.addTask(description))
                        newTaskDescription = ""
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                List {
                    ForEach(store.tasks) { task in
                        Text(task.description)
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            store.send(.removeTask(store.tasks[index].id))
                        }
                    }
                }
            }
            .navigationTitle("Tareas")
        }
    }
}
