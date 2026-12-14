extension Synchronizer {

    // swift-linter:disable:next unconditional unchecked sendable
    // REASON: N is an integer generic parameter, a value, not a type; nothing of a caller's type is stored.
    // swift-linter:disable:next unchecked sendable without reason
    // REASON: mutex guards every mutable field (conditions, waiterCounts): each read and write happens between mutex.lock() and mutex.unlock(), or inside a condition wait, which holds it again before it returns.
    public final class Blocking<let N: Int>: @unchecked Sendable {
        // swift-linter:disable:next lock without reason
        // REASON: this type is the fleet's blocking lock primitive: a thread parks on a condition, which only a kernel mutex can release and take back as one step; the mutex is this type's own lock, not a guard over a caller's state.
        @usableFromInline
        internal let mutex = POSIX.Kernel.Thread.Mutex()

        // swift-linter:disable:next lock without reason
        // REASON: these are the condition variables the primitive exists for: a thread blocks on one until another thread signals it; an actor or an atomic cannot park a thread.
        @usableFromInline
        internal var conditions: InlineArray<N, POSIX.Kernel.Thread.Condition>

        @usableFromInline
        internal var waiterCounts: InlineArray<N, Int>

        public init() {
            precondition(N >= 1, "Synchronizer.Blocking requires at least 1 condition variable")
            self.conditions = InlineArray { _ in POSIX.Kernel.Thread.Condition() }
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

    @usableFromInline
    internal func slot(_ condition: Ordinal) -> Int {
        let index = Int(bitPattern: condition)
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        return index
    }
}

extension Synchronizer.Blocking {
    public func wait(condition: Ordinal = .zero) {
        conditions[slot(condition)].wait(mutex: mutex)
    }

    public func wait(condition: Ordinal = .zero, timeout: Swift.Duration) -> Bool {
        conditions[slot(condition)].wait(mutex: mutex, timeout: timeout)
    }

    public func wait(condition: Ordinal = .zero, until deadline: Clock.Continuous.Deadline) -> Bool {
        guard let remaining = deadline.remaining(at: Clock.Continuous.now) else {
            wait(condition: condition)
            return true
        }
        guard remaining > .zero else { return false }
        return wait(condition: condition, timeout: remaining)
    }

    public func signal(condition: Ordinal = .zero) {
        conditions[slot(condition)].signal()
    }

    public func broadcast(condition: Ordinal = .zero) {
        conditions[slot(condition)].broadcast()
    }

    public func waiters(condition: Ordinal = .zero) -> Cardinal {
        Cardinal(UInt(waiterCounts[slot(condition)]))
    }
}

extension Synchronizer.Blocking {

    public var counted: Counted { Counted(sync: self) }
}
