extension Synchronizer.Blocking {

    public struct Broadcast: Sendable {
        @usableFromInline
        internal let sync: Synchronizer.Blocking<N>

        @inlinable
        package init(sync: Synchronizer.Blocking<N>) {
            self.sync = sync
        }
    }

    public var broadcast: Broadcast {
        Broadcast(sync: self)
    }
}

extension Synchronizer.Blocking.Broadcast {

    /// Wakes every waiter on every condition.
    public func all() {
        (0..<N).forEach { index in
            sync.conditions[index].broadcast()
        }
    }
}
