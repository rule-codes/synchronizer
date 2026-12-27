public import Finite

extension Synchronizer {

    public final class Owning<let N: Int, Value: ~Copyable> {
        // SAFETY: this type is the fleet's blocking lock primitive that owns its value: a thread parks on a condition, which only a kernel mutex can release and take back as one step; Mutex has no condition to wait on.
        @usableFromInline
        internal let mutex = Kernel.Thread.Mutex()

        // SAFETY: these are the condition variables the primitive exists for: a thread blocks on one until another thread signals it; an actor or an atomic cannot park a thread.
        @usableFromInline
        internal let conditions: InlineArray<N, Kernel.Thread.Condition>

        @usableFromInline
        internal var value: Value

        public init(_ value: consuming Value) {
            self.conditions = InlineArray { _ in Kernel.Thread.Condition() }
            self.value = value
        }
    }
}

// swift-linter:disable:next unconditional unchecked sendable
// REASON: N is an integer generic parameter, a value, not a type; Value, the one stored type parameter, is constrained to Sendable.
// SAFETY: mutex guards value, the one mutable field: each read and write of it happens inside a body that synchronize or wait calls between mutex.lock() and mutex.unlock(). A wait gives the mutex up only between two calls of its body, when no access to value is open, and holds it again before the next call. mutex and conditions are let.
extension Synchronizer.Owning: @unchecked Sendable where Value: Sendable & ~Copyable {}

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
        condition: Finite::Finite.Ordinal<N>,
        _ body: (inout Value) throws(E) -> R?
    ) throws(E) -> R {
        mutex.lock()
        defer { mutex.unlock() }
        while true {
            if let result = try body(&value) {
                return result
            }
            conditions[condition].wait(mutex: mutex)
        }
    }

    public func wait<R, E: Swift.Error>(
        condition: Finite::Finite.Ordinal<N>,
        until deadline: Clock.Continuous.Deadline,
        _ body: (inout Value, _ expired: Bool) throws(E) -> R?
    ) throws(E) -> R? {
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
                _ = conditions[condition].wait(mutex: mutex, timeout: remaining)
            } else {
                conditions[condition].wait(mutex: mutex)
            }
        }
    }

    public func signal(condition: Finite::Finite.Ordinal<N>) {
        conditions[condition].signal()
    }

    public func broadcast(condition: Finite::Finite.Ordinal<N>) {
        conditions[condition].broadcast()
    }
}
