internal import Kernel_Thread
internal import Synchronization
internal import Synchronizer

extension Synchronizer.Laws {

    final class Overlap: Sendable {
        private let started = Atomic<Int>(0)
        private let inside = Atomic<Int>(0)
        private let found = Atomic<Bool>(false)
    }
}

extension Synchronizer.Laws.Overlap {

    var isFound: Bool { found.load(ordering: .sequentiallyConsistent) }

    func rounds(_ enter: (() -> Void) -> Void) {
        started.wrappingAdd(1, ordering: .sequentiallyConsistent)
        while started.load(ordering: .sequentiallyConsistent) < 2 { Kernel.Thread.yield() }
        for _ in 0..<200 where !isFound { enter(pass) }
    }

    private func pass() {
        inside.wrappingAdd(1, ordering: .sequentiallyConsistent)
        for _ in 0..<100 where !isFound {
            if inside.load(ordering: .sequentiallyConsistent) > 1 {
                found.store(true, ordering: .sequentiallyConsistent)
            }
            Kernel.Thread.yield()
        }
        inside.wrappingSubtract(1, ordering: .sequentiallyConsistent)
    }
}
