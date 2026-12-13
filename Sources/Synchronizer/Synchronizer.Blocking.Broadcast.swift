extension Synchronizer.Blocking {

    public struct Broadcast: Sendable {
        // swift-linter:disable:next lock without reason
        // REASON: not a second lock: this is a view of the Synchronizer.Blocking it was made from, the lock primitive itself, and holds only that reference to name its broadcast calls.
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
        for index in (0..<N) {
            sync.conditions[index].broadcast()
        }
    }
}
