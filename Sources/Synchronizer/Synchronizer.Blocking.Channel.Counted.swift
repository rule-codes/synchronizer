extension Synchronizer.Blocking.Channel {

    public struct Counted: Sendable {
        // swift-linter:disable:next lock without reason
        // REASON: not a second lock: this is a view of a channel of the Synchronizer.Blocking it was made from, the lock primitive itself, and holds only that channel to name its counted waits.
        @usableFromInline
        internal let channel: Synchronizer.Blocking<2>.Channel

        @inlinable
        package init(channel: Synchronizer.Blocking<2>.Channel) {
            self.channel = channel
        }
    }
}

extension Synchronizer.Blocking.Channel.Counted {

    public func wait() {
        channel.sync.counted.wait(condition: channel.condition)
    }

    public func wait(timeout: Swift.Duration) -> Bool {
        channel.sync.counted.wait(condition: channel.condition, timeout: timeout)
    }

    public func wait(until deadline: Clock.Continuous.Deadline) -> Bool {
        channel.sync.counted.wait(condition: channel.condition, until: deadline)
    }

    @discardableResult
    public func signal() -> Bool {
        channel.sync.counted.signal(condition: channel.condition)
    }

    @discardableResult
    public func broadcast() -> Bool {
        channel.sync.counted.broadcast(condition: channel.condition)
    }
}
