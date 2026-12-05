extension Synchronizer.Blocking where N == 2 {

    public var worker: Channel {
        Channel(sync: self, condition: 0)
    }

    public var deadline: Channel {
        Channel(sync: self, condition: 1)
    }

    public struct Channel: Sendable {
        @usableFromInline
        internal let sync: Synchronizer.Blocking<2>

        @usableFromInline
        internal let condition: Ordinal

        @inlinable
        package init(sync: Synchronizer.Blocking<2>, condition: Ordinal) {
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

    /// The waits on this channel that count their waiters, and the signals that act only when one is counted.
    public var counted: Counted { Counted(channel: self) }
}

extension Synchronizer.Blocking.Channel {

    @available(*, deprecated, renamed: "counted.wait()")
    public func waitTracked() {
        counted.wait()
    }

    @available(*, deprecated, renamed: "counted.wait(timeout:)")
    public func waitTracked(timeout: Swift.Duration) -> Bool {
        counted.wait(timeout: timeout)
    }

    @available(*, deprecated, renamed: "counted.signal()")
    @discardableResult
    public func signalIfWaiters() -> Bool {
        counted.signal()
    }

    @available(*, deprecated, renamed: "counted.broadcast()")
    @discardableResult
    public func broadcastIfWaiters() -> Bool {
        counted.broadcast()
    }
}
