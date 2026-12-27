extension Synchronizer.Erased {

    @usableFromInline
    internal final class Box<Source: Synchronizer.`Protocol` & Sendable & ~Copyable>: Synchronizer.`Protocol`, Sendable {
        @usableFromInline
        internal let source: Source

        @inlinable
        internal init(_ source: consuming Source) {
            self.source = source
        }
    }
}

extension Synchronizer.Erased.Box where Source: ~Copyable {

    @inlinable
    internal func synchronize<R, E: Swift.Error>(
        _ body: () throws(E) -> R
    ) throws(E) -> R {
        try source.synchronize(body)
    }
}
