extension Synchronizer {

    // swift-linter:disable:next unconditional unchecked sendable
    // REASON: N is an integer generic parameter, a value, not a type; nothing of a caller's type is stored.
    // swift-linter:disable:next unchecked sendable without reason
    // REASON: mutex guards every mutable field (conditions, waiterCounts): each read and write happens between mutex.lock() and mutex.unlock(), or inside a condition wait, which holds it again before it returns.
    public final class Blocking<let N: Int>: @unchecked Sendable {
        @usableFromInline
        internal let mutex = Kernel.Thread.Mutex()

        @usableFromInline
        internal var conditions: InlineArray<N, Kernel.Thread.Condition>

        @usableFromInline
        internal var waiterCounts: InlineArray<N, Int>

        public init() {
            precondition(N >= 1, "Synchronizer.Blocking requires at least 1 condition variable")
            self.conditions = InlineArray { _ in Kernel.Thread.Condition() }
            self.waiterCounts = InlineArray { _ in 0 }
        }
    }
}

extension Synchronizer.Blocking: Synchronizer.`Protocol` {

    @inlinable
    public borrowing func synchronize<R, E: Swift.Error>(
        _ body: () throws(E) -> R
    ) throws(E) -> R {
        mutex.lock()
        defer { mutex.unlock() }
        return try body()
    }
}

extension Synchronizer.Blocking {

    @inlinable
    public func lock() {
        mutex.lock()
    }

    @inlinable
    public func unlock() {
        mutex.unlock()
    }
}

extension Synchronizer.Blocking {

    /// The index of `condition` in the N conditions; traps when it is not below N.
    @usableFromInline
    internal func slot(_ condition: Ordinal) -> Int {
        let index = Int(bitPattern: condition)
        precondition(index >= 0 && index < N, "Condition index \(index) out of bounds (0..<\(N))")
        return index
    }
}

extension Synchronizer.Blocking {
    public func wait(condition: Ordinal = .zero) {
        conditions[slot(condition)].wait(mutex: mutex)
    }

    public func wait(condition: Ordinal = .zero, timeout: Swift.Duration) -> Bool {
        conditions[slot(condition)].wait(mutex: mutex, timeout: timeout)
    }

    public func signal(condition: Ordinal = .zero) {
        conditions[slot(condition)].signal()
    }

    public func broadcast(condition: Ordinal = .zero) {
        conditions[slot(condition)].broadcast()
    }

    /// The threads blocked in `counted.wait(condition:)` on `condition`; plain waits are not counted.
    public func waiters(condition: Ordinal = .zero) -> Cardinal {
        Cardinal(UInt(waiterCounts[slot(condition)]))
    }
}

extension Synchronizer.Blocking {

    /// The waits that count their waiters, and the signals that act only when one is counted.
    public var counted: Counted { Counted(sync: self) }
}

extension Synchronizer.Blocking {

    @available(*, deprecated, message: "rewrite: wait(condition: Ordinal(UInt($0)))")
    @_disfavoredOverload
    public func wait(condition index: Int) {
        wait(condition: Ordinal(UInt(index)))
    }

    @available(*, deprecated, message: "rewrite: wait(condition: Ordinal(UInt($0)), timeout: $1)")
    @_disfavoredOverload
    public func wait(condition index: Int, timeout: Swift.Duration) -> Bool {
        wait(condition: Ordinal(UInt(index)), timeout: timeout)
    }

    @available(*, deprecated, message: "rewrite: signal(condition: Ordinal(UInt($0)))")
    @_disfavoredOverload
    public func signal(condition index: Int) {
        signal(condition: Ordinal(UInt(index)))
    }

    @available(*, deprecated, message: "rewrite: broadcast(condition: Ordinal(UInt($0)))")
    @_disfavoredOverload
    public func broadcast(condition index: Int) {
        broadcast(condition: Ordinal(UInt(index)))
    }

    @available(*, deprecated, message: "rewrite: broadcast.all()")
    public func broadcastAll() {
        broadcast.all()
    }

    @available(*, deprecated, message: "rewrite: Int(bitPattern: waiters(condition: Ordinal(UInt($0))))")
    @_disfavoredOverload
    public func waiters(condition: Int) -> Int {
        Int(bitPattern: waiters(condition: Ordinal(UInt(condition))))
    }

    @available(*, deprecated, message: "rewrite: counted.wait()")
    public func waitTracked() {
        counted.wait()
    }

    @available(*, deprecated, message: "rewrite: counted.wait(condition: Ordinal(UInt($0)))")
    public func waitTracked(condition index: Int) {
        counted.wait(condition: Ordinal(UInt(index)))
    }

    @available(*, deprecated, message: "rewrite: counted.wait(timeout: $0)")
    public func waitTracked(timeout: Swift.Duration) -> Bool {
        counted.wait(timeout: timeout)
    }

    @available(*, deprecated, message: "rewrite: counted.wait(condition: Ordinal(UInt($0)), timeout: $1)")
    public func waitTracked(condition index: Int, timeout: Swift.Duration) -> Bool {
        counted.wait(condition: Ordinal(UInt(index)), timeout: timeout)
    }

    @available(*, deprecated, message: "rewrite: counted.signal()")
    public func signalIfWaiters() -> Bool {
        counted.signal()
    }

    @available(*, deprecated, message: "rewrite: counted.signal(condition: Ordinal(UInt($0)))")
    public func signalIfWaiters(condition index: Int) -> Bool {
        counted.signal(condition: Ordinal(UInt(index)))
    }

    @available(*, deprecated, message: "rewrite: counted.broadcast()")
    public func broadcastIfWaiters() -> Bool {
        counted.broadcast()
    }

    @available(*, deprecated, message: "rewrite: counted.broadcast(condition: Ordinal(UInt($0)))")
    public func broadcastIfWaiters(condition index: Int) -> Bool {
        counted.broadcast(condition: Ordinal(UInt(index)))
    }
}
