import Foundation
import ComposableArchitecture
import IdentifiedCollections

/// Dependencia inyectable de Google AI (Gemini) para TCA.
/// En producción lee `GEMINI_API_KEY` desde entorno mediante `GoogleAIClient.fromEnvironment()`.
public struct GoogleAIDependency: Sendable {
    public var generateText: @Sendable (_ prompt: String, _ systemInstruction: String?) async throws -> String

    public init(
        generateText: @escaping @Sendable (_ prompt: String, _ systemInstruction: String?) async throws -> String
    ) {
        self.generateText = generateText
    }
}

extension GoogleAIDependency: DependencyKey {
    public static let liveValue = GoogleAIDependency { prompt, systemInstruction in
        let client = try GoogleAIClient.fromEnvironment()
        return try await client.generateText(
            prompt: prompt,
            systemInstruction: systemInstruction
        )
    }

    public static let testValue = GoogleAIDependency { _, _ in
        throw GoogleAIError.missingAPIKey
    }
}

extension DependencyValues {
    public var googleAI: GoogleAIDependency {
        get { self[GoogleAIDependency.self] }
        set { self[GoogleAIDependency.self] = newValue }
    }
}

@Reducer
public struct AppFeature {
    @ObservableState
    public struct State: Equatable {
        public var tasks: IdentifiedArrayOf<TaskItem>
        public var isLoadingAI: Bool
        public var aiResponse: String?
        public var aiErrorMessage: String?

        public init(
            tasks: IdentifiedArrayOf<TaskItem> = [],
            isLoadingAI: Bool = false,
            aiResponse: String? = nil,
            aiErrorMessage: String? = nil
        ) {
            self.tasks = tasks
            self.isLoadingAI = isLoadingAI
            self.aiResponse = aiResponse
            self.aiErrorMessage = aiErrorMessage
        }
    }

    public enum Action: Equatable {
        case addTask(String)
        case removeTask(TaskItem.ID)
        case summarizeTasks
        case suggestTasks(String)
        case runAICommand(String)
        case aiSummaryResponse(String)
        case suggestedTasksResponse([String])
        case aiRequestFailed(String)
        case clearAIMessage
    }

    @Dependency(\.uuid) var uuid
    @Dependency(\.googleAI) var googleAI

    public init() {}

    public var body: some ReducerOf<Self> {
        Reduce { state, action in
            switch action {
            case let .addTask(description):
                let trimmed = description.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else { return .none }
                state.tasks.append(TaskItem(id: uuid(), description: trimmed))
                return .none

            case let .removeTask(id):
                state.tasks.remove(id: id)
                return .none

            case .summarizeTasks:
                guard !state.tasks.isEmpty else {
                    state.aiErrorMessage = "Agrega al menos una tarea antes de resumir con IA."
                    state.aiResponse = nil
                    return .none
                }

                let taskList = state.tasks
                    .map { "- \($0.description)" }
                    .joined(separator: "\n")
                let prompt = "Resume y sugiere un orden de prioridad breve para estas tareas:\n\(taskList)"
                let systemInstruction = "Eres un asistente de productividad. Responde en español, de forma clara y concisa."

                state.isLoadingAI = true
                state.aiResponse = nil
                state.aiErrorMessage = nil

                return .run { send in
                    do {
                        let text = try await googleAI.generateText(prompt, systemInstruction)
                        await send(.aiSummaryResponse(text))
                    } catch is CancellationError {
                        return
                    } catch {
                        await send(.aiRequestFailed(error.localizedDescription))
                    }
                }

            case let .suggestTasks(goal):
                let trimmedGoal = goal.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmedGoal.isEmpty else {
                    state.aiErrorMessage = "Escribe una meta o tema en el campo de texto para pedir sugerencias."
                    state.aiResponse = nil
                    return .none
                }

                let prompt = "Propón exactamente 3 tareas breves y accionables para: \(trimmedGoal). Escribe una tarea por línea, sin explicación adicional."
                let systemInstruction = "Responde únicamente con 3 tareas concretas en español, una por línea."

                state.isLoadingAI = true
                state.aiResponse = nil
                state.aiErrorMessage = nil

                return .run { send in
                    do {
                        let text = try await googleAI.generateText(prompt, systemInstruction)
                        let suggestions = Self.parseTaskSuggestions(from: text)
                        await send(.suggestedTasksResponse(suggestions))
                    } catch is CancellationError {
                        return
                    } catch {
                        await send(.aiRequestFailed(error.localizedDescription))
                    }
                }

            case let .runAICommand(command):
                let trimmed = command.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !trimmed.isEmpty else {
                    state.aiErrorMessage = "Escribe una orden para enviar a IA Yarsy."
                    state.aiResponse = nil
                    return .none
                }

                let context: String
                if state.tasks.isEmpty {
                    context = "Sin tareas registradas actualmente."
                } else {
                    context = "Tareas actuales:\n" + state.tasks.map { "- \($0.description)" }.joined(separator: "\n")
                }

                let prompt = "\(context)\n\nOrden del usuario: \(trimmed)"
                let systemInstruction = "Eres IA Yarsy, el orquestador multi-agente de productividad. Responde en español de forma clara y breve."

                state.isLoadingAI = true
                state.aiResponse = nil
                state.aiErrorMessage = nil

                return .run { send in
                    do {
                        let text = try await googleAI.generateText(prompt, systemInstruction)
                        await send(.aiSummaryResponse(text))
                    } catch is CancellationError {
                        return
                    } catch {
                        await send(.aiRequestFailed(error.localizedDescription))
                    }
                }

            case let .aiSummaryResponse(summary):
                state.isLoadingAI = false
                state.aiResponse = summary
                state.aiErrorMessage = nil
                return .none

            case let .suggestedTasksResponse(suggestions):
                state.isLoadingAI = false
                guard !suggestions.isEmpty else {
                    state.aiErrorMessage = "La IA no devolvió tareas sugeridas."
                    state.aiResponse = nil
                    return .none
                }
                for suggestion in suggestions {
                    state.tasks.append(TaskItem(id: uuid(), description: suggestion))
                }
                state.aiResponse = "Se agregaron \(suggestions.count) tareas sugeridas por Gemini."
                state.aiErrorMessage = nil
                return .none

            case let .aiRequestFailed(message):
                state.isLoadingAI = false
                state.aiErrorMessage = message
                state.aiResponse = nil
                return .none

            case .clearAIMessage:
                state.aiResponse = nil
                state.aiErrorMessage = nil
                return .none
            }
        }
    }

    /// Convierte texto en líneas con viñetas o numeración en una lista limpia de tareas.
    public static func parseTaskSuggestions(from text: String) -> [String] {
        text
            .split(whereSeparator: \.isNewline)
            .compactMap { rawLine in
                var line = rawLine.trimmingCharacters(in: .whitespacesAndNewlines)
                guard !line.isEmpty else { return nil }

                if let first = line.first, first == "-" || first == "*" || first == "•" {
                    line.removeFirst()
                    line = line.trimmingCharacters(in: .whitespacesAndNewlines)
                } else {
                    var digitsEnd = line.startIndex
                    while digitsEnd < line.endIndex, line[digitsEnd].isNumber {
                        digitsEnd = line.index(after: digitsEnd)
                    }
                    if digitsEnd > line.startIndex,
                       digitsEnd < line.endIndex,
                       line[digitsEnd] == "." || line[digitsEnd] == ")" {
                        let afterMarker = line.index(after: digitsEnd)
                        line = String(line[afterMarker...]).trimmingCharacters(in: .whitespacesAndNewlines)
                    }
                }

                return line.isEmpty ? nil : line
            }
    }
}
