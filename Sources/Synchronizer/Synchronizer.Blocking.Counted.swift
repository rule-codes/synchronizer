public import Finite
internal import Synchronization

extension Synchronizer.Blocking {

    public struct Counted: Sendable {
        // SAFETY: not a second lock: this is a view of the Synchronizer.Blocking it was made from, the lock primitive itself, and holds only that reference to name its counted waits.
        @usableFromInline
        internal let sync: Synchronizer.Blocking<N>

        @inlinable
        package init(sync: Synchronizer.Blocking<N>) {
            self.sync = sync
        }
    }
}

extension Synchronizer.Blocking.Counted {

    public func wait(condition: Finite::Finite.Ordinal<N>) {
        sync.waiterCounts[condition].wrappingAdd(1, ordering: .relaxed)
        defer { sync.waiterCounts[condition].wrappingSubtract(1, ordering: .relaxed) }
        sync.conditions[condition].wait(mutex: sync.mutex)
    }

    public func wait(condition: Finite::Finite.Ordinal<N>, timeout: Swift.Duration) -> Bool {
        sync.waiterCounts[condition].wrappingAdd(1, ordering: .relaxed)
        defer { sync.waiterCounts[condition].wrappingSubtract(1, ordering: .relaxed) }
        return sync.conditions[condition].wait(mutex: sync.mutex, timeout: timeout)
    }

    public func wait(condition: Finite::Finite.Ordinal<N>, until deadline: Clock.Continuous.Deadline) -> Bool {
        guard let remaining = deadline.remaining(at: Clock.Continuous.now) else {
            wait(condition: condition)
            return true
        }
        guard remaining > .zero else { return false }
        return wait(condition: condition, timeout: remaining)
    }

    @discardableResult
    public func signal(condition: Finite::Finite.Ordinal<N>) -> Bool {
        guard sync.waiters(condition: condition) > .zero else { return false }
        sync.conditions[condition].signal()
        return true
    }

    @discardableResult
    public func broadcast(condition: Finite::Finite.Ordinal<N>) -> Bool {
        guard sync.waiters(condition: condition) > .zero else { return false }
        sync.conditions[condition].broadcast()
        return true
    }
}
