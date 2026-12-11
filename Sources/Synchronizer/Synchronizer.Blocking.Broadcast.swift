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

    public func all() {
        for index in (0..<N) {
            sync.conditions[index].broadcast()
        }
    }
}
