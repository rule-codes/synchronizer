public import Kernel_Thread
public import Synchronizer

extension Synchronizer {
    public enum Laws {}
}

extension Synchronizer.Laws {

    private struct Fault: Swift.Error {
        let call: Int
    }

    public static func once<Lock: Synchronizer.`Protocol` & ~Copyable & ~Escapable>(
        _ lock: borrowing Lock
    ) -> Bool {
        var thrown = 0
        var fault: Int?
        do throws(Fault) {
            try lock.synchronize { () throws(Fault) in
                thrown += 1
                throw Fault(call: thrown)
            }
        } catch {
            fault = error.call
        }
        var returned = 0
        let result = lock.synchronize { () -> Int in
            returned += 1
            return returned
        }
        return thrown == 1 && fault == 1 && returned == 1 && result == 1
    }

    public static func excludes<Lock: Synchronizer.`Protocol` & Sendable & ~Copyable>(
        _ lock: consuming Lock
    ) throws(Kernel.Thread.Error) -> Bool {
        let lock = Shared(lock)
        return try excludes { body in lock.value.synchronize(body) }
    }

    public static func excludes<Value: Synchronizable & Sendable & ~Copyable>(
        everyReadOf value: consuming Value
    ) throws(Kernel.Thread.Error) -> Bool where Value.Synchronizer: ~Copyable & ~Escapable {
        let value = Shared(value)
        return try excludes { body in value.value.synchronizer.synchronize(body) }
    }

    public static func excludes(
        _ enter: @escaping @Sendable (() -> Void) -> Void
    ) throws(Kernel.Thread.Error) -> Bool {
        let overlap = Overlap()
        let other = try Kernel.Thread.spawn { overlap.rounds(enter) }
        overlap.rounds(enter)
        try other.join()
        return !overlap.isFound
    }
}

extension Synchronizer.Laws {

    private final class Shared<Value: Sendable & ~Copyable>: Sendable {
        let value: Value

        init(_ value: consuming Value) {
            self.value = value
        }
    }
}
