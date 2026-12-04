extension Synchronizer {

    /// A synchronizer of any type, stored without it. Copies share the synchronizer they wrap.
    // swift-linter:disable:next unchecked sendable without reason
    // REASON: the one stored closure calls only the wrapped synchronizer's synchronize(_:), whose job is to be called from several threads at once, and the source is taken sending, so no other reference to it is left.
    public struct Erased: Synchronizer.`Protocol`, @unchecked Sendable {
        @usableFromInline
        internal let _runSynced: (() -> Void) -> Void

        @inlinable
        public init(_ source: sending some Synchronizer.`Protocol`) {
            self._runSynced = { body in
                source.synchronize { body() }
            }
        }

        @inlinable
        public init(consuming source: consuming sending some Synchronizer.`Protocol` & ~Copyable) {
            self._runSynced = { body in
                source.synchronize { body() }
            }
        }
    }
}

extension Synchronizer.Erased {
    @inlinable
    public borrowing func synchronize<R, E: Swift.Error>(
        _ body: () throws(E) -> R
    ) throws(E) -> R {
        var captured: Result<R, E>?
        _runSynced {
            captured = Result { () throws(E) -> R in try body() }
        }
        guard let result = captured else {
            preconditionFailure("_runSynced returned without running its body")
        }
        return try result.get()
    }
}

@available(*, deprecated, renamed: "Synchronizer.Erased")
public typealias Synchronize = Synchronizer.Erased
