internal import Finite

extension Synchronizer.Blocking {

    public struct Broadcast: Sendable {
        // SAFETY: not a second lock: this is a view of the Synchronizer.Blocking it was made from, the lock primitive itself, and holds only that reference to name its broadcast calls.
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

    public func all() {
        var next = Finite::Finite.Ordinal<N>(exactly: 0)
        while let condition = next {
            sync.conditions[condition].broadcast()
            next = condition.successor()
        }
    }
}
