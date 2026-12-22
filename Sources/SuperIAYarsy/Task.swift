import Foundation
import Collections
import IdentifiedCollections

/// Modelo de tarea de la aplicación.
/// Se nombra `TaskItem` para evitar conflicto con `_Concurrency.Task`.
public struct TaskItem: Identifiable, Equatable, Hashable, Sendable {
    public let id: UUID
    public let description: String

    public init(id: UUID = UUID(), description: String) {
        self.id = id
        self.description = description
    }
}

public final class TaskManager {
    public private(set) var tasks: IdentifiedArrayOf<TaskItem>

    public init(tasks: IdentifiedArrayOf<TaskItem> = []) {
        self.tasks = tasks
    }

    @discardableResult
    public func addTask(description: String, id: UUID = UUID()) -> TaskItem {
        let task = TaskItem(id: id, description: description)
        tasks.append(task)
        return task
    }

    public func removeTask(id: UUID) {
        tasks.remove(id: id)
    }
}
