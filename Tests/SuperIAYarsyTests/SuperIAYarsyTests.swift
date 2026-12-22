import XCTest
import Clocks
import ComposableArchitecture
@testable import SuperIAYarsy

final class SuperIAYarsyTests: XCTestCase {
    func testTaskManagerAddAndRemove() {
        let manager = TaskManager()
        let fixedID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!

        let added = manager.addTask(description: "Primera tarea", id: fixedID)
        XCTAssertEqual(added, TaskItem(id: fixedID, description: "Primera tarea"))
        XCTAssertEqual(manager.tasks.count, 1)

        manager.removeTask(id: fixedID)
        XCTAssertTrue(manager.tasks.isEmpty)
    }

    @MainActor
    func testAppFeatureAddAndRemoveTask() async {
        let fixedID = UUID(uuidString: "00000000-0000-0000-0000-000000000001")!
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        } withDependencies: {
            $0.uuid = .constant(fixedID)
        }

        await store.send(.addTask("  Comprar leche  ")) {
            $0.tasks.append(TaskItem(id: fixedID, description: "Comprar leche"))
        }

        await store.send(.removeTask(fixedID)) {
            $0.tasks.remove(id: fixedID)
        }
    }

    @MainActor
    func testAppFeatureIgnoresBlankTask() async {
        let store = TestStore(initialState: AppFeature.State()) {
            AppFeature()
        }

        await store.send(.addTask("   "))
    }

    func testAppRouterMatchesHomeAndTask() throws {
        XCTAssertEqual(try appRouter.match(path: "/home"), .home)

        let taskID = UUID(uuidString: "11111111-2222-3333-4444-555555555555")!
        XCTAssertEqual(try appRouter.match(path: "/tasks/\(taskID.uuidString)"), .task(taskID))
    }

    func testConcurrentTasksReturnsSortedSquares() async throws {
        let runner = ConcurrentTasks(clock: ImmediateClock())
        let results = try await runner.executeTasks(count: 5, delay: .seconds(1))
        XCTAssertEqual(results, [1, 4, 9, 16, 25])
    }

    func testMonetizationManagerRejectsEmptyKey() {
        let manager = MonetizationManager()
        XCTAssertFalse(manager.configure(apiKey: "   "))
        XCTAssertFalse(manager.isConfigured)
    }
}
