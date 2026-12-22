import Foundation
import Clocks
import ConcurrencyExtras

public final class ConcurrentTasks {
    private let clock: any Clock<Duration>

    public init(clock: any Clock<Duration> = ContinuousClock()) {
        self.clock = clock
    }

    /// Espera `delay` usando el reloj inyectado y calcula los cuadrados de `1...count` en paralelo.
    public func executeTasks(
        count: Int = 5,
        delay: Duration = .seconds(1)
    ) async throws -> [Int] {
        guard count > 0 else { return [] }

        try await clock.sleep(for: delay)

        let results = await withTaskGroup(of: Int.self, returning: [Int].self) { group in
            for i in 1...count {
                group.addTask {
                    return i * i
                }
            }

            var values: [Int] = []
            values.reserveCapacity(count)
            for await result in group {
                values.append(result)
            }
            return values
        }

        return results.sorted()
    }
}
