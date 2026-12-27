extension Synchronizer {

    public struct Erased: Synchronizer.`Protocol`, Sendable {
        @usableFromInline
        internal let source: any Synchronizer.`Protocol` & Sendable

        @inlinable
        public init(_ source: some Synchronizer.`Protocol` & Sendable) {
            self.source = source
        }

        @inlinable
        public init(consuming source: consuming some Synchronizer.`Protocol` & Sendable & ~Copyable) {
            self.source = Box(source)
        }
    }
}

extension Synchronizer.Erased {
    @inlinable
    public borrowing func synchronize<R, E: Swift.Error>(
        _ body: () throws(E) -> R
    ) throws(E) -> R {
        try source.synchronize(body)
    }
}
