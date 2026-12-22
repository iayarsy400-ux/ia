import Foundation
import ComposableArchitecture
import IdentifiedCollections

@Reducer
public struct AppFeature {
    @ObservableState
    public struct State: Equatable {
        public var tasks: IdentifiedArrayOf<TaskItem>

        public init(tasks: IdentifiedArrayOf<TaskItem> = []) {
            self.tasks = tasks
        }
    }

    public enum Action: Equatable {
        case addTask(String)
        case removeTask(TaskItem.ID)
    }

    @Dependency(\.uuid) var uuid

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
            }
        }
    }
}
