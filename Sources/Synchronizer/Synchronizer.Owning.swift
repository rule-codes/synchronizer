extension Synchronizer {

    public final class Owning<let N: Int, Value: ~Copyable> {
        // swift-linter:disable:next lock without reason
        // REASON: this type is the fleet's blocking lock primitive that owns its value: a thread parks on a condition, which only a kernel mutex can release and take back as one step; Mutex has no condition to wait on.
        @usableFromInline
        internal let mutex = Kernel.Thread.Mutex()

        // swift-linter:disable:next lock without reason
        // REASON: these are the condition variables the primitive exists for: a thread blocks on one until another thread signals it; an actor or an atomic cannot park a thread.
        @usableFromInline
        internal let conditions: InlineArray<N, Kernel.Thread.Condition>

        @usableFromInline
        internal var value: Value

        public init(_ value: consuming Value) {
            precondition(N >= 1, "Synchronizer.Owning requires at least 1 condition variable")
            self.conditions = InlineArray { _ in Kernel.Thread.Condition() }
            self.value = value
        }
    }
}

// swift-linter:disable:next unconditional unchecked sendable
// REASON: N is an integer generic parameter, a value, not a type; Value, the one stored type parameter, is constrained to Sendable.
// swift-linter:disable:next unchecked sendable without reason
// REASON: mutex guards value, the one mutable field: each read and write of it happens inside a body that synchronize or wait calls between mutex.lock() and mutex.unlock(). A wait gives the mutex up only between two calls of its body, when no access to value is open, and holds it again before the next call. mutex and conditions are let.
extension Synchronizer.Owning: @unchecked Sendable where Value: Sendable & ~Copyable {}

extension Synchronizer.Owning where Value: ~Copyable {

    @usableFromInline
    internal func slot(_ condition: Ordinal) -> Int {
        let index = Int(bitPattern: condition)
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        return index
    }
}

extension Synchronizer.Owning where Value: ~Copyable {

    @inlinable
    public func synchronize<R: ~Copyable, E: Swift.Error>(
        _ body: (inout Value) throws(E) -> R
    ) throws(E) -> R {
        mutex.lock()
        defer { mutex.unlock() }
        return try body(&value)
    }

    public func wait<R, E: Swift.Error>(
        condition: Ordinal = .zero,
        _ body: (inout Value) throws(E) -> R?
    ) throws(E) -> R {
        let index = slot(condition)
        mutex.lock()
        defer { mutex.unlock() }
        while true {
            if let result = try body(&value) {
                return result
            }
            conditions[index].wait(mutex: mutex)
        }
    }

    public func wait<R, E: Swift.Error>(
        condition: Ordinal = .zero,
        until deadline: Clock.Continuous.Deadline,
        _ body: (inout Value, _ expired: Bool) throws(E) -> R?
    ) throws(E) -> R? {
        let index = slot(condition)
        mutex.lock()
        defer { mutex.unlock() }
        while true {
            let remaining = deadline.remaining(at: Clock.Continuous.now)
            let expired = remaining.map { $0 <= .zero } ?? false
            if let result = try body(&value, expired) {
                return result
            }
            if expired {
                return nil
            }
            if let remaining {
                _ = conditions[index].wait(mutex: mutex, timeout: remaining)
            } else {
                conditions[index].wait(mutex: mutex)
            }
        }
    }

    public func signal(condition: Ordinal = .zero) {
        conditions[slot(condition)].signal()
    }

    public func broadcast(condition: Ordinal = .zero) {
        conditions[slot(condition)].broadcast()
    }
}
