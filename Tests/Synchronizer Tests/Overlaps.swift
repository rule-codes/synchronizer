import Kernel_Thread
import Synchronization

final class Overlaps: Sendable {
    private let inside = Atomic<Int>(0)
    private let found = Atomic<Int>(0)
}

extension Overlaps {
    func pass() {
        if inside.wrappingAdd(1, ordering: .sequentiallyConsistent).oldValue > 0 {
            found.wrappingAdd(1, ordering: .sequentiallyConsistent)
        }
        Kernel.Thread.yield()
        inside.wrappingSubtract(1, ordering: .sequentiallyConsistent)
    }

    static func count(_ enter: @escaping @Sendable (Overlaps) -> Void) throws -> Int {
        let overlaps = Overlaps()
        let started = Atomic<Int>(0)
        let rounds: @Sendable () -> Void = {
            started.wrappingAdd(1, ordering: .sequentiallyConsistent)
            while started.load(ordering: .sequentiallyConsistent) < 2 { Kernel.Thread.yield() }
            for _ in 0..<2_000 { enter(overlaps) }
        }
        let first = try Kernel.Thread.spawn { rounds() }
        let second = try Kernel.Thread.spawn { rounds() }
        try first.join()
        try second.join()
        return overlaps.found.load(ordering: .sequentiallyConsistent)
    }
}
