import Synchronization
import Synchronizer
import Testing

enum `Synchronizer.Erased Tests` {}

extension `Synchronizer.Erased Tests` {
    @Suite
    struct Test {}
}

extension `Synchronizer.Erased Tests`.Test {
    @Suite
    struct `Type Erasure` {}
}

extension `Synchronizer.Erased Tests`.Test.`Type Erasure` {
    @Test
    func `wraps Synchronizer.Blocking via default init`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let source = Synchronizer.Blocking<1>()
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let witness = Synchronizer.Erased(source)
        let result = witness.synchronize { 42 }
        #expect(result == 42)
    }

    @Test
    func `wraps Synchronizer.Blocking<2> via default init`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let source = Synchronizer.Blocking<2>()
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let witness = Synchronizer.Erased(source)
        let result: Int = witness.synchronize { 7 }
        #expect(result == 7)
    }

    @Test
    func `witness copy shares captured source`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let source = Synchronizer.Blocking<1>()
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let witness = Synchronizer.Erased(source)
        let copy = witness

        let a = witness.synchronize { 1 }
        let b = copy.synchronize { 2 }
        #expect(a == 1)
        #expect(b == 2)
    }

    @Test
    func `witness preserves return value`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let source = Synchronizer.Blocking<1>()
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let witness = Synchronizer.Erased(source)
        struct Pair: Equatable {
            let a: Int
            let b: Int
        }
        let result = witness.synchronize { Pair(a: 7, b: 13) }
        #expect(result == Pair(a: 7, b: 13))
    }

    @Test
    func `witness rethrows typed error`() {
        enum WitnessError: Swift.Error, Equatable { case faulted }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let source = Synchronizer.Blocking<1>()
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let witness = Synchronizer.Erased(source)
        do throws(WitnessError) {
            let _ = try witness.synchronize { () throws(WitnessError) -> Int in
                throw .faulted
            }
            Issue.record("expected throw")
        } catch {
            #expect(error == .faulted)
        }
    }

    @Test
    func `witness is Sendable`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let source = Synchronizer.Blocking<1>()
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let witness = Synchronizer.Erased(source)

        func acceptsSendable<S: Sendable>(_ s: S) -> S { s }
        let _ = acceptsSendable(witness)
    }
}

extension `Synchronizer.Erased Tests`.Test.`Type Erasure` {
    @Test
    func `a consumed source still takes and releases its lock`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let witness = Synchronizer.Erased(consuming: Synchronizer.Blocking<1>())
        let first = witness.synchronize { 1 }
        let second = witness.synchronize { 2 }
        #expect(first == 1)
        #expect(second == 2)
    }
}
