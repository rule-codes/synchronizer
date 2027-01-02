import Kernel_Thread
import Standard_Library_Extensions_Test_Support
import Synchronization
import Synchronizer
import Synchronizer_Test_Support
import Testing

@Suite(.hang)
struct `Synchronizer.Owning Tests` {}

extension `Synchronizer.Owning Tests` {
    @Suite
    struct `Unit` {}
}

extension `Synchronizer.Owning Tests`.Unit {
    @Test
    func `synchronize changes the state and returns the result of its body`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(41)
        let seen = sync.synchronize { (state: inout Int) -> Int in
            state += 1
            return state
        }
        #expect(seen == 42)
        #expect(sync.synchronize { (state: inout Int) -> Int in state } == 42)
    }

    @Test
    func `synchronize rethrows the typed error of its body`() {
        enum Fault: Swift.Error, Equatable {
            case fault
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(0)
        do throws(Fault) {
            try sync.synchronize { (state: inout Int) throws(Fault) in
                state = 7
                throw .fault
            }
            Issue.record("expected throw")
        } catch {
            #expect(error == .fault)
        }
        #expect(sync.synchronize { (state: inout Int) -> Int in state } == 7)
    }

    @Test
    func `synchronize owns a state that cannot be copied`() {
        struct Token: ~Copyable {
            var uses: Int
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(Token(uses: 0))
        sync.synchronize { (token: inout Token) in token.uses += 1 }
        #expect(sync.synchronize { (token: inout Token) -> Int in token.uses } == 1)
    }

    @Test
    func `wait returns at once when its body has a result`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(3)
        let taken = sync.wait(condition: 0) { (state: inout Int) -> Int? in
            guard state > 0 else { return nil }
            state -= 1
            return state
        }
        #expect(taken == 2)
    }

    @Test
    func `wait until a passed deadline calls its body once and returns nil`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<2, _>(0)
        let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
        var told = false
        let result = sync.wait(condition: 1, until: deadline) { (calls: inout Int, expired: Bool) -> Int? in
            calls += 1
            told = expired
            return nil
        }
        #expect(result == nil)
        #expect(told)
        #expect(sync.synchronize { (calls: inout Int) -> Int in calls } == 1)
    }

    @Test
    func `wait until a passed deadline still returns a result that is ready`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(5)
        let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
        let result = sync.wait(condition: 0, until: deadline) { (state: inout Int, _: Bool) -> Int? in state }
        #expect(result == 5)
    }

    @Test
    func `a waiter that counts itself gets a last call at its deadline and leaves no count`() {
        struct State: Sendable {
            var waiters = 0
            var lastCalls = 0
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(State())
        let deadline = Clock.Continuous.Deadline.after(.milliseconds(20), from: Clock.Continuous.now)
        var waiting = false

        let result = sync.wait(condition: 0, until: deadline) { (state: inout State, expired: Bool) -> Int? in
            if waiting {
                state.waiters -= 1
                waiting = false
            }
            if expired {
                state.lastCalls += 1
                return nil
            }
            state.waiters += 1
            waiting = true
            return nil
        }

        let state = sync.synchronize { (state: inout State) -> State in state }
        #expect(result == nil)
        #expect(state.lastCalls == 1)
        #expect(state.waiters == 0)
    }
}

extension `Synchronizer.Owning Tests` {
    @Suite
    struct `Integration` {}
}

extension `Synchronizer.Owning Tests`.Integration {
    @Test
    func `increments from several threads are all kept`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(0)
        let rounds = 10_000

        let first = try Kernel.Thread.spawn {
            for _ in 0..<rounds {
                sync.synchronize { (state: inout Int) in state += 1 }
            }
        }
        let second = try Kernel.Thread.spawn {
            for _ in 0..<rounds {
                sync.synchronize { (state: inout Int) in state += 1 }
            }
        }
        for _ in 0..<rounds {
            sync.synchronize { (state: inout Int) in state += 1 }
        }
        try first.join()
        try second.join()

        #expect(sync.synchronize { (state: inout Int) -> Int in state } == 3 * rounds)
    }

    @Test
    func `a waiter is woken by a change and sees it`() throws {
        struct State: Sendable {
            var waiting = false
            var open = false
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(State())
        let calls = Atomic<Int>(0)

        let waiter = try Kernel.Thread.spawn {
            sync.wait(condition: 0) { (state: inout State) -> Void? in
                calls.wrappingAdd(1, ordering: .relaxed)
                if !state.waiting {
                    state.waiting = true
                    sync.broadcast(condition: 0)
                }
                return state.open ? () : nil
            }
        }

        sync.wait(condition: 0) { (state: inout State) -> Void? in
            guard state.waiting else {
                return nil
            }
            state.open = true
            sync.broadcast(condition: 0)
            return ()
        }
        try waiter.join()

        #expect(calls.load(ordering: .relaxed) >= 2)
        #expect(sync.synchronize { (state: inout State) -> Bool in state.open })
    }

    @Test
    func `a signal on one condition wakes a waiter on that condition`() throws {
        struct State: Sendable {
            var ready = 0
            var first = false
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<2, _>(State())

        let first = try Kernel.Thread.spawn {
            sync.wait(condition: 0) { (state: inout State) -> Void? in
                state.ready |= 1
                sync.broadcast(condition: 1)
                return state.first ? () : nil
            }
        }

        sync.wait(condition: 1) { (state: inout State) -> Void? in
            guard state.ready == 1 else { return nil }
            state.first = true
            sync.signal(condition: 0)
            return ()
        }
        try first.join()

        let state = sync.synchronize { (state: inout State) -> State in state }
        #expect(state.first)
        #expect(state.ready == 1)
    }

    @Test
    func `a wait without a change ends at its deadline`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(0)
        let deadline = Clock.Continuous.Deadline.after(.milliseconds(20), from: Clock.Continuous.now)

        let result = sync.wait(condition: 0, until: deadline) { (calls: inout Int, _: Bool) -> Int? in
            calls += 1
            return nil
        }

        #expect(result == nil)
        #expect(deadline.hasExpired(at: Clock.Continuous.now))
        #expect(sync.synchronize { (calls: inout Int) -> Int in calls } >= 2)
    }

    @Test
    func `a change before the deadline ends the wait with its result`() throws {
        struct State: Sendable {
            var waiting = false
            var value: Int?
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(State())
        let deadline = Clock.Continuous.Deadline.after(.seconds(60), from: Clock.Continuous.now)

        let writer = try Kernel.Thread.spawn {
            sync.wait(condition: 0) { (state: inout State) -> Void? in
                guard state.waiting else {
                    return nil
                }
                state.value = 9
                sync.signal(condition: 0)
                return ()
            }
        }

        let result = sync.wait(condition: 0, until: deadline) { (state: inout State, _: Bool) -> Int? in
            if !state.waiting {
                state.waiting = true
                sync.broadcast(condition: 0)
            }
            return state.value
        }
        try writer.join()

        #expect(result == 9)
        #expect(!deadline.hasExpired(at: Clock.Continuous.now))
    }
}

extension `Synchronizer.Owning Tests`.Unit {
    @Test
    func `a wait with no deadline never reports that it expired`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(0)
        let result = sync.wait(condition: 0, until: .never) { (_: inout Int, expired: Bool) -> Bool? in
            expired
        }
        #expect(result == false)
    }
}

extension `Synchronizer.Owning Tests`.Unit {
    @Test
    func `a lock without conditions still guards its state`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<0, _>(1)
        sync.synchronize { (state: inout Int) in state += 1 }
        #expect(sync.synchronize { (state: inout Int) -> Int in state } == 2)
    }

    #if os(macOS) || os(Linux) || os(Windows)
        @Test
        func `a state with a negative number of conditions has no lock`() async {
            await #expect(processExitsWith: .failure) {
                // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
                _ = Conditions<Int, -1>.Owning(1)
            }
        }
    #endif
}

extension `Synchronizer.Owning Tests`.Integration {
    @Test
    func `the body of a wait runs in one thread at a time`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(0)
        let excluded = try Synchronizer.Laws.excludes { body in
            sync.wait(condition: 0) { (_: inout Int) -> Void? in body() }
        }
        #expect(excluded)
    }

    @Test
    func `the body of a wait with a deadline runs in one thread at a time`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<1, _>(0)
        let excluded = try Synchronizer.Laws.excludes { body in
            _ = sync.wait(condition: 0, until: .never) { (_: inout Int, _: Bool) -> Void? in body() }
        }
        #expect(excluded)
    }

    @Test
    func `a wait without a deadline ends at the change it waits for`() throws {
        struct State: Sendable {
            var waiting = false
            var open = false
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Owning<2, _>(State())
        let opener = try Kernel.Thread.spawn {
            sync.wait(condition: 0) { (state: inout State) -> Void? in
                guard state.waiting else { return nil }
                state.open = true
                sync.signal(condition: 1)
                return ()
            }
        }

        let expired = sync.wait(condition: 1, until: .never) { (state: inout State, expired: Bool) -> Bool? in
            state.waiting = true
            sync.signal(condition: 0)
            return state.open ? expired : nil
        }
        try opener.join()

        #expect(expired == false)
    }
}
