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
                    TextField("Nueva tarea o meta...", text: $newTaskDescription)
                        .textFieldStyle(.roundedBorder)

                    Button("Agregar") {
                        let description = newTaskDescription.isEmpty ? "Nueva tarea" : newTaskDescription
                        store.send(.addTask(description))
                        newTaskDescription = ""
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding(.horizontal)

                HStack(spacing: 12) {
                    Button("Resumir con IA") {
                        store.send(.summarizeTasks)
                    }
                    .buttonStyle(.bordered)
                    .disabled(store.isLoadingAI || store.tasks.isEmpty)

                    Button("Sugerir con IA") {
                        store.send(.suggestTasks(newTaskDescription))
                        newTaskDescription = ""
                    }
                    .buttonStyle(.bordered)
                    .disabled(store.isLoadingAI || newTaskDescription.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(.horizontal)

                if store.isLoadingAI {
                    ProgressView("Consultando a Gemini...")
                        .padding(.horizontal)
                }

                if let aiResponse = store.aiResponse {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(aiResponse)
                            .font(.subheadline)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Cerrar") {
                            store.send(.clearAIMessage)
                        }
                        .font(.caption)
                    }
                    .padding(12)
                    .background(Color(.secondarySystemBackground))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

                if let aiErrorMessage = store.aiErrorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(aiErrorMessage)
                            .font(.subheadline)
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Button("Cerrar") {
                            store.send(.clearAIMessage)
                        }
                        .font(.caption)
                    }
                    .padding(12)
                    .background(Color.red.opacity(0.08))
                    .cornerRadius(12)
                    .padding(.horizontal)
                }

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
