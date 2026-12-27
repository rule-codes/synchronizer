public import Finite
public import Synchronization

extension Synchronizer {

    public final class Blocking<let N: Int>: Sendable {
        // SAFETY: this type is the fleet's blocking lock primitive: a thread parks on a condition, which only a kernel mutex can release and take back as one step; the mutex is this type's own lock, not a guard over a caller's state.
        @usableFromInline
        internal let mutex = Kernel.Thread.Mutex()

        // SAFETY: these are the condition variables the primitive exists for: a thread blocks on one until another thread signals it; an actor or an atomic cannot park a thread.
        @usableFromInline
        internal let conditions: InlineArray<N, Kernel.Thread.Condition>

        // SAFETY: a counted wait adds and takes away its own thread, and waiters(condition:) may read the count from a thread that does not hold the mutex, so each count is an atomic.
        @usableFromInline
        internal let waiterCounts: InlineArray<N, Atomic<UInt>>

        public init() {
            self.conditions = InlineArray { _ in Kernel.Thread.Condition() }
            self.waiterCounts = InlineArray { _ in Atomic(0) }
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
    public func wait(condition: Finite::Finite.Ordinal<N>) {
        conditions[condition].wait(mutex: mutex)
    }

    public func wait(condition: Finite::Finite.Ordinal<N>, timeout: Swift.Duration) -> Bool {
        conditions[condition].wait(mutex: mutex, timeout: timeout)
    }

    public func wait(condition: Finite::Finite.Ordinal<N>, until deadline: Clock.Continuous.Deadline) -> Bool {
        guard let remaining = deadline.remaining(at: Clock.Continuous.now) else {
            wait(condition: condition)
            return true
        }
        guard remaining > .zero else { return false }
        return wait(condition: condition, timeout: remaining)
    }

    public func signal(condition: Finite::Finite.Ordinal<N>) {
        conditions[condition].signal()
    }

    public func broadcast(condition: Finite::Finite.Ordinal<N>) {
        conditions[condition].broadcast()
    }

    public func waiters(condition: Finite::Finite.Ordinal<N>) -> Cardinal {
        Cardinal(waiterCounts[condition].load(ordering: .relaxed))
    }
}

extension Synchronizer.Blocking {

    public var counted: Counted { Counted(sync: self) }
}
