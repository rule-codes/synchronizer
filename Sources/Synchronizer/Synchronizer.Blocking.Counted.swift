extension Synchronizer.Blocking {

    public struct Counted: Sendable {
        // swift-linter:disable:next lock without reason
        // REASON: not a second lock: this is a view of the Synchronizer.Blocking it was made from, the lock primitive itself, and holds only that reference to name its counted waits.
        @usableFromInline
        internal let sync: Synchronizer.Blocking<N>

        @inlinable
        package init(sync: Synchronizer.Blocking<N>) {
            self.sync = sync
        }
    }
}

extension Synchronizer.Blocking.Counted {

    public func wait(condition: Ordinal = .zero) {
        let index = sync.slot(condition)
        sync.waiterCounts[index] += 1
        defer {
            sync.waiterCounts[index] -= 1
            assert(sync.waiterCounts[index] >= 0, "Waiter count underflow")
        }
        sync.conditions[index].wait(mutex: sync.mutex)
    }

    public func wait(condition: Ordinal = .zero, timeout: Swift.Duration) -> Bool {
        let index = sync.slot(condition)
        sync.waiterCounts[index] += 1
        defer {
            sync.waiterCounts[index] -= 1
            assert(sync.waiterCounts[index] >= 0, "Waiter count underflow")
        }
        return sync.conditions[index].wait(mutex: sync.mutex, timeout: timeout)
    }

    public func wait(condition: Ordinal = .zero, until deadline: Clock.Continuous.Deadline) -> Bool {
        guard let remaining = deadline.remaining(at: Clock.Continuous.now) else {
            wait(condition: condition)
            return true
        }
        guard remaining > .zero else { return false }
        return wait(condition: condition, timeout: remaining)
    }

    @discardableResult
    public func signal(condition: Ordinal = .zero) -> Bool {
        let index = sync.slot(condition)
        guard sync.waiterCounts[index] > 0 else { return false }
        sync.conditions[index].signal()
        return true
    }

    @discardableResult
    public func broadcast(condition: Ordinal = .zero) -> Bool {
        let index = sync.slot(condition)
        guard sync.waiterCounts[index] > 0 else { return false }
        sync.conditions[index].broadcast()
        return true
    }
}
