import Foundation
import CustomDump
import SwiftyBeaver

public enum TaskLogger {
    private static let logger = SwiftyBeaver.self
    private static var isConfigured = false

    public static func configure() {
        guard !isConfigured else { return }
        logger.addDestination(ConsoleDestination())
        isConfigured = true
    }

    public static func logTask(_ task: TaskItem) {
        configure()
        var dump = ""
        customDump(task, to: &dump)
        logger.info("Task [\(task.id.uuidString)]: \(task.description)\n\(dump)")
    }
}
