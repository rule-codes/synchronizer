extension Synchronizer.Blocking {

    public struct Counted: Sendable {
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

    /// Signals `condition` when a counted waiter is blocked on it, and returns whether one was.
    @discardableResult
    public func signal(condition: Ordinal = .zero) -> Bool {
        let index = sync.slot(condition)
        guard sync.waiterCounts[index] > 0 else { return false }
        sync.conditions[index].signal()
        return true
    }

    /// Broadcasts `condition` when a counted waiter is blocked on it, and returns whether one was.
    @discardableResult
    public func broadcast(condition: Ordinal = .zero) -> Bool {
        let index = sync.slot(condition)
        guard sync.waiterCounts[index] > 0 else { return false }
        sync.conditions[index].broadcast()
        return true
    }
}
