extension Synchronizer {

    public final class Blocking<let N: Int>: @unsafe @unchecked Sendable {
        @usableFromInline
        internal let mutex = Kernel.Thread.Mutex()

        @usableFromInline
        internal var conditions: InlineArray<N, Kernel.Thread.Condition>

        @usableFromInline
        internal var waiterCounts: InlineArray<N, Int>

        public init() {
            precondition(N >= 1, "Synchronizer.Blocking requires at least 1 condition variable")
            self.conditions = InlineArray { _ in Kernel.Thread.Condition() }
            self.waiterCounts = InlineArray { _ in 0 }
        }
    }
}

extension Synchronizer.Blocking: Synchronizer.`Protocol` {

    @inlinable
    public borrowing func synchronize<R, E: Swift.Error>(
        _ body: () throws(E) -> R
    ) throws(E) -> R {
        mutex.lock()
        defer { mutex.unlock() }
        return try body()
    }
}

extension Synchronizer.Blocking {

    @inlinable
    public func lock() {
        mutex.lock()
    }

    @inlinable
    public func unlock() {
        mutex.unlock()
    }
}

extension Synchronizer.Blocking {
    public func wait(condition index: Int = 0) {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        conditions[index].wait(mutex: mutex)
    }

    public func wait(condition index: Int = 0, timeout: Swift.Duration) -> Bool {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        return conditions[index].wait(mutex: mutex, timeout: timeout)
    }

    public func signal(condition index: Int = 0) {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        conditions[index].signal()
    }

    public func broadcast(condition index: Int = 0) {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        conditions[index].broadcast()
    }

    public func broadcastAll() {
        (0..<N).forEach { i in
            conditions[i].broadcast()
        }
    }
}

extension Synchronizer.Blocking {
    public func waiters(condition: Int = 0) -> Int {
        precondition(
            condition >= 0 && condition < N,
            "Condition index \(condition) out of bounds (0..<\(N))"
        )
        return waiterCounts[condition]
    }

    public func waitTracked(condition index: Int = 0) {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        waiterCounts[index] += 1
        defer {
            waiterCounts[index] -= 1
            assert(waiterCounts[index] >= 0, "Waiter count underflow")
        }
        conditions[index].wait(mutex: mutex)
    }

    public func waitTracked(condition index: Int = 0, timeout: Swift.Duration) -> Bool {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        waiterCounts[index] += 1
        defer {
            waiterCounts[index] -= 1
            assert(waiterCounts[index] >= 0, "Waiter count underflow")
        }
        return conditions[index].wait(mutex: mutex, timeout: timeout)
    }

    public func signalIfWaiters(condition index: Int = 0) -> Bool {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        guard waiterCounts[index] > 0 else { return false }
        conditions[index].signal()
        return true
    }

    public func broadcastIfWaiters(condition index: Int = 0) -> Bool {
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        guard waiterCounts[index] > 0 else { return false }
        conditions[index].broadcast()
        return true
    }
}
