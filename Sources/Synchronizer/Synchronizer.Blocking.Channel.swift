public import Finite

extension Synchronizer.Blocking where N == 2 {

    public var worker: Channel {
        Channel(sync: self, condition: 0)
    }

    public var deadline: Channel {
        Channel(sync: self, condition: 1)
    }

    public struct Channel: Sendable {
        // SAFETY: not a second lock: this is a view of the Synchronizer.Blocking it was made from, the lock primitive itself, and holds only that reference with the one condition it names.
        @usableFromInline
        internal let sync: Synchronizer.Blocking<2>

        @usableFromInline
        internal let condition: Finite::Finite.Ordinal<2>

        @inlinable
        package init(sync: Synchronizer.Blocking<2>, condition: Finite::Finite.Ordinal<2>) {
            self.sync = sync
            self.condition = condition
        }
    }
}

extension Synchronizer.Blocking.Channel {

    public func wait() {
        sync.wait(condition: condition)
    }

    public func wait(timeout: Swift.Duration) -> Bool {
        sync.wait(condition: condition, timeout: timeout)
    }

    public func wait(until deadline: Clock.Continuous.Deadline) -> Bool {
        sync.wait(condition: condition, until: deadline)
    }

    public func signal() {
        sync.signal(condition: condition)
    }

    public func broadcast() {
        sync.broadcast(condition: condition)
    }

    public var waiters: Int {
        Int(bitPattern: sync.waiters(condition: condition))
    }
}

extension Synchronizer.Blocking.Channel {

    public var counted: Counted { Counted(channel: self) }
}
