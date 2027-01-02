import Kernel_Thread
import Standard_Library_Extensions_Test_Support
import Synchronizer
import Synchronizer_Test_Support
import Testing

@Suite(.hang)
struct `Synchronizer.Laws Tests` {}

private struct Open: Synchronizer.`Protocol` {
    func synchronize<R, E: Swift.Error>(_ body: () throws(E) -> R) throws(E) -> R { try body() }
}

private struct Twice: Synchronizer.`Protocol` {
    func synchronize<R, E: Swift.Error>(_ body: () throws(E) -> R) throws(E) -> R {
        _ = try body()
        return try body()
    }
}

private struct Retrying: Synchronizer.`Protocol` {
    func synchronize<R, E: Swift.Error>(_ body: () throws(E) -> R) throws(E) -> R {
        do throws(E) { return try body() } catch { return try body() }
    }
}

private struct Account: Synchronizable, Sendable {
    // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
    let synchronizer = Synchronizer::Synchronizer.Blocking<1>()
}

private struct Forgetful: Synchronizable, Sendable {
    // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
    var synchronizer: Synchronizer::Synchronizer.Blocking<1> { .init() }
}

extension `Synchronizer.Laws Tests` {
    @Test
    func `a blocking lock keeps every law`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let lock = Synchronizer.Blocking<1>()
        #expect(Synchronizer.Laws.once(lock))
        #expect(try Synchronizer.Laws.excludes(lock))
    }

    @Test
    func `an erased lock keeps every law`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let lock = Synchronizer.Erased(Synchronizer.Blocking<2>())
        #expect(Synchronizer.Laws.once(lock))
        #expect(try Synchronizer.Laws.excludes(lock))
    }

    @Test
    func `an erased lock that took its source keeps every law`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let lock = Synchronizer.Erased(consuming: Synchronizer.Blocking<1>())
        #expect(Synchronizer.Laws.once(lock))
        #expect(try Synchronizer.Laws.excludes(lock))
    }

    @Test
    func `a value that stores its lock excludes through every read of it`() throws {
        #expect(try Synchronizer.Laws.excludes(everyReadOf: Account()))
    }
    @Test
    func `a body run twice breaks once`() {
        #expect(!Synchronizer.Laws.once(Twice()))
    }

    @Test
    func `a body run again after it threw breaks once`() {
        #expect(!Synchronizer.Laws.once(Retrying()))
    }

    @Test
    func `a synchronizer that holds no lock breaks excludes`() throws {
        #expect(try !Synchronizer.Laws.excludes(Open()))
    }

    @Test
    func `a value that makes a new lock for every read breaks excludes`() throws {
        #expect(try !Synchronizer.Laws.excludes(everyReadOf: Forgetful()))
    }
}
