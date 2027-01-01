import Kernel_Thread
import Standard_Library_Extensions_Test_Support
import Synchronization
import Synchronizer
import Testing

@Suite
struct `Synchronizer.Blocking Tests` {}

extension `Synchronizer.Blocking Tests` {
    @Suite
    struct `Unit` {}
}

extension `Synchronizer.Blocking Tests`.Unit {
    @Test
    func `waiters starts at zero`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        sync.lock()
        #expect(sync.waiters(condition: 0) == 0)
        sync.unlock()
    }

    @Test
    func `signalIfWaiters returns false when no waiters`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        sync.lock()
        let result = sync.counted.signal(condition: 0)
        sync.unlock()
        #expect(result == false)
    }

    @Test
    func `broadcastIfWaiters returns false when no waiters`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        sync.lock()
        let result = sync.counted.broadcast(condition: 0)
        sync.unlock()
        #expect(result == false)
    }

    @Test
    func `Dual Channel waiters starts at zero`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        sync.lock()
        #expect(sync.worker.waiters == 0)
        #expect(sync.deadline.waiters == 0)
        sync.unlock()
    }

    @Test
    func `Dual Channel signalIfWaiters returns false when empty`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        sync.lock()
        #expect(sync.worker.counted.signal() == false)
        #expect(sync.deadline.counted.signal() == false)
        sync.unlock()
    }

    @Test
    func `Dual Channel broadcastIfWaiters returns false when empty`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        sync.lock()
        #expect(sync.worker.counted.broadcast() == false)
        #expect(sync.deadline.counted.broadcast() == false)
        sync.unlock()
    }
}

extension `Synchronizer.Blocking Tests` {
    @Suite
    struct `Integration` {}
}

private func lock<let count: Int>(_ sync: Synchronizer.Blocking<count>, once arrived: () -> Bool) {
    sync.lock()
    while !arrived() {
        sync.unlock()
        Kernel.Thread.yield()
        sync.lock()
    }
}

extension `Synchronizer.Blocking Tests`.Integration {
    @Test(.hang)
    func `waitTracked increments waiters`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let waiterReady = Atomic<Bool>(false)
        let shouldWake = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiterReady.store(true, ordering: .releasing)
            while !shouldWake.load(ordering: .acquiring) {
                sync.counted.wait(condition: 0)
            }
            sync.unlock()
        }

        lock(sync, once: { waiterReady.load(ordering: .acquiring) })
        let count = sync.waiters(condition: 0)
        shouldWake.store(true, ordering: .releasing)
        sync.broadcast(condition: 0)
        sync.unlock()

        try handle.join()

        #expect(count == 1)
    }

    @Test(.hang)
    func `waitTracked decrements waiters after wakeup`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let threadDone = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            _ = sync.counted.wait(condition: 0, timeout: .milliseconds(10))
            sync.unlock()
            threadDone.store(true, ordering: .releasing)
        }

        try handle.join()

        sync.lock()
        let count = sync.waiters(condition: 0)
        sync.unlock()

        #expect(count == 0)
        #expect(threadDone.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `signalIfWaiters returns true and wakes one waiter`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let waiterReady = Atomic<Bool>(false)
        let waiterWoken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiterReady.store(true, ordering: .releasing)
            sync.counted.wait(condition: 0)
            waiterWoken.store(true, ordering: .releasing)
            sync.unlock()
        }

        lock(sync, once: { waiterReady.load(ordering: .acquiring) })
        let hadWaiters = sync.counted.signal(condition: 0)
        sync.unlock()

        try handle.join()

        #expect(hadWaiters == true)
        #expect(waiterWoken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `broadcastIfWaiters returns true and wakes all waiters`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let waitersReady = Atomic<Int>(0)
        let waitersWoken = Atomic<Int>(0)
        let numWaiters = 3

        let handle1 = try Kernel.Thread.spawn {
            sync.lock()
            waitersReady.wrappingAdd(1, ordering: .releasing)
            sync.counted.wait(condition: 0)
            waitersWoken.wrappingAdd(1, ordering: .releasing)
            sync.unlock()
        }
        let handle2 = try Kernel.Thread.spawn {
            sync.lock()
            waitersReady.wrappingAdd(1, ordering: .releasing)
            sync.counted.wait(condition: 0)
            waitersWoken.wrappingAdd(1, ordering: .releasing)
            sync.unlock()
        }
        let handle3 = try Kernel.Thread.spawn {
            sync.lock()
            waitersReady.wrappingAdd(1, ordering: .releasing)
            sync.counted.wait(condition: 0)
            waitersWoken.wrappingAdd(1, ordering: .releasing)
            sync.unlock()
        }

        lock(sync, once: { waitersReady.load(ordering: .acquiring) >= numWaiters })
        let count = sync.waiters(condition: 0)
        let hadWaiters = sync.counted.broadcast(condition: 0)
        sync.unlock()

        try handle1.join()
        try handle2.join()
        try handle3.join()

        #expect(Int(bitPattern: count) == numWaiters)
        #expect(hadWaiters == true)
        #expect(waitersWoken.load(ordering: .acquiring) == numWaiters)
    }

    @Test(.hang)
    func `timeout waitTracked still decrements count`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let timedOut = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            let result = sync.counted.wait(condition: 0, timeout: .milliseconds(10))
            timedOut.store(!result, ordering: .releasing)
            sync.unlock()
        }

        try handle.join()

        sync.lock()
        let count = sync.waiters(condition: 0)
        sync.unlock()

        #expect(count == 0)
        #expect(timedOut.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `mixed wait and waitTracked - broadcast still wakes tracked waiters`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let trackedReady = Atomic<Bool>(false)
        let trackedWoken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            trackedReady.store(true, ordering: .releasing)
            sync.counted.wait(condition: 0)
            trackedWoken.store(true, ordering: .releasing)
            sync.unlock()
        }

        lock(sync, once: { trackedReady.load(ordering: .acquiring) })
        sync.broadcast(condition: 0)
        sync.unlock()

        try handle.join()

        #expect(trackedWoken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `Dual Channel waitTracked works`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiterReady = Atomic<Bool>(false)
        let waiterWoken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiterReady.store(true, ordering: .releasing)
            sync.worker.counted.wait()
            waiterWoken.store(true, ordering: .releasing)
            sync.unlock()
        }

        lock(sync, once: { waiterReady.load(ordering: .acquiring) })
        let count = sync.worker.waiters
        let hadWaiters = sync.worker.counted.broadcast()
        sync.unlock()

        try handle.join()

        #expect(count == 1)
        #expect(hadWaiters == true)
        #expect(waiterWoken.load(ordering: .acquiring) == true)
    }

    @Test
    func `synchronize executes body under lock`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let result = sync.synchronize { 42 }
        #expect(result == 42)
    }

    @Test
    func `synchronize rethrows typed error`() {
        enum SyncTestError: Swift.Error, Equatable {
            case fault
        }

        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        do throws(SyncTestError) {
            let _ = try sync.synchronize { () throws(SyncTestError) -> Int in
                throw .fault
            }
            Issue.record("expected throw")
        } catch {
            #expect(error == .fault)
        }
    }
}

extension `Synchronizer.Blocking Tests`.Integration {
    @Test(.hang, .bug("https://github.com/rule-codes/Issues/issues/432"))
    func `an early wake keeps the same deadline`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let deadline = Clock.Continuous.Deadline.after(.milliseconds(500), from: Clock.Continuous.now)

        sync.lock()
        let handle = try Kernel.Thread.spawn {
            Kernel.Thread.sleep(.milliseconds(250))
            sync.lock()
            sync.signal(condition: 0)
            sync.unlock()
        }

        let woken = sync.wait(condition: 0, until: deadline)
        let wokenAt = Clock.Continuous.now
        var expired = false
        while !expired {
            expired = !sync.wait(condition: 0, until: deadline)
        }
        let expiredAt = Clock.Continuous.now
        sync.unlock()
        try handle.join()

        #expect(woken)
        #expect(!deadline.hasExpired(at: wokenAt))
        #expect(deadline.hasExpired(at: expiredAt))
        #expect(deadline.remaining(at: wokenAt).map { $0 < .milliseconds(500) } == true)
        #expect(deadline.instant.map { expiredAt.offset - $0.offset < .milliseconds(200) } == true)
    }

    @Test(.hang)
    func `a passed deadline returns false at once`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
        sync.lock()
        #expect(sync.wait(condition: 0, until: deadline) == false)
        #expect(sync.counted.wait(condition: 0, until: deadline) == false)
        #expect(sync.worker.wait(until: deadline) == false)
        #expect(sync.worker.counted.wait(until: deadline) == false)
        #expect(sync.waiters(condition: 0) == 0)
        sync.unlock()
    }

    @Test(.hang)
    func `counted wait until a deadline counts the waiter and times out`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let deadline = Clock.Continuous.Deadline.after(.milliseconds(10), from: Clock.Continuous.now)
        sync.lock()
        var expired = false
        while !expired {
            expired = !sync.deadline.counted.wait(until: deadline)
        }
        #expect(sync.deadline.waiters == 0)
        sync.unlock()
        #expect(deadline.hasExpired(at: Clock.Continuous.now))
    }
}

extension `Synchronizer.Blocking Tests`.Integration {
    @Test(.hang)
    func `a channel signal wakes the waiter of its own condition`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiterReady = Atomic<Bool>(false)
        let done = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiterReady.store(true, ordering: .releasing)
            while !done.load(ordering: .acquiring) {
                sync.deadline.wait()
            }
            sync.unlock()
        }

        lock(sync, once: { waiterReady.load(ordering: .acquiring) })
        done.store(true, ordering: .releasing)
        sync.deadline.signal()
        sync.unlock()

        try handle.join()

        #expect(done.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `a channel broadcast ends a timed wait on its condition before the timeout`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiterReady = Atomic<Bool>(false)
        let woken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiterReady.store(true, ordering: .releasing)
            woken.store(sync.worker.wait(timeout: .seconds(30)), ordering: .releasing)
            sync.unlock()
        }

        lock(sync, once: { waiterReady.load(ordering: .acquiring) })
        sync.worker.broadcast()
        sync.unlock()

        try handle.join()

        #expect(woken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `broadcast all wakes the waiters of every condition`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waitersReady = Atomic<Int>(0)
        let waitersWoken = Atomic<Int>(0)

        let first = try Kernel.Thread.spawn {
            sync.lock()
            waitersReady.wrappingAdd(1, ordering: .releasing)
            if sync.wait(condition: 0, timeout: .seconds(30)) {
                waitersWoken.wrappingAdd(1, ordering: .releasing)
            }
            sync.unlock()
        }
        let second = try Kernel.Thread.spawn {
            sync.lock()
            waitersReady.wrappingAdd(1, ordering: .releasing)
            if sync.deadline.wait(timeout: .seconds(30)) {
                waitersWoken.wrappingAdd(1, ordering: .releasing)
            }
            sync.unlock()
        }

        lock(sync, once: { waitersReady.load(ordering: .acquiring) >= 2 })
        sync.broadcast.all()
        sync.unlock()

        try first.join()
        try second.join()

        #expect(waitersWoken.load(ordering: .acquiring) == 2)
    }

    @Test(.hang)
    func `a plain wait is woken by a signal`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let waiterReady = Atomic<Bool>(false)
        let done = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiterReady.store(true, ordering: .releasing)
            while !done.load(ordering: .acquiring) {
                sync.wait(condition: 0)
            }
            sync.unlock()
        }

        lock(sync, once: { waiterReady.load(ordering: .acquiring) })
        done.store(true, ordering: .releasing)
        sync.signal(condition: 0)
        sync.unlock()

        try handle.join()

        #expect(done.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `a counted channel wait that times out leaves no waiter`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        sync.lock()
        var timedOut = false
        while !timedOut {
            timedOut = !sync.worker.counted.wait(timeout: .milliseconds(10))
        }
        #expect(sync.worker.waiters == 0)
        sync.unlock()
    }
}

extension `Synchronizer.Blocking Tests`.Unit {
    @Test
    func `a lock without conditions still guards its body`() {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<0>()
        sync.broadcast.all()
        #expect(sync.synchronize { 1 } == 1)
    }

    #if os(macOS) || os(Linux) || os(Windows)
        @Test(.hang)
        func `a lock with a negative number of conditions has no value`() async {
            await #expect(processExitsWith: .failure) {
                // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
                _ = Conditions<Int, -1>.Blocking()
            }
        }
    #endif
}

extension `Synchronizer.Blocking Tests`.Integration {
    @Test(.hang)
    func `a wait without a deadline ends at its signal`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiting = Atomic<Bool>(false)
        let woken = Atomic<Bool>(false)
        let changed = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiting.store(true, ordering: .releasing)
            while !changed.load(ordering: .acquiring) {
                woken.store(sync.wait(condition: 1, until: .never), ordering: .releasing)
            }
            sync.unlock()
        }

        while !waiting.load(ordering: .acquiring) { Kernel.Thread.yield() }
        sync.lock()
        changed.store(true, ordering: .releasing)
        sync.signal(condition: 1)
        sync.unlock()
        try handle.join()

        #expect(woken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `a counted wait without a deadline ends at its signal`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiting = Atomic<Bool>(false)
        let woken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiting.store(true, ordering: .releasing)
            woken.store(sync.counted.wait(condition: 1, until: .never), ordering: .releasing)
            sync.unlock()
        }

        while !waiting.load(ordering: .acquiring) { Kernel.Thread.yield() }
        sync.lock()
        #expect(sync.counted.signal(condition: 1))
        sync.unlock()
        try handle.join()

        #expect(woken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `a counted channel wait is woken before its timeout`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiting = Atomic<Bool>(false)
        let woken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiting.store(true, ordering: .releasing)
            woken.store(sync.worker.counted.wait(timeout: .seconds(30)), ordering: .releasing)
            sync.unlock()
        }

        while !waiting.load(ordering: .acquiring) { Kernel.Thread.yield() }
        sync.lock()
        #expect(sync.worker.counted.signal())
        sync.unlock()
        try handle.join()

        #expect(woken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `a channel wait is woken before its deadline`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiting = Atomic<Bool>(false)
        let woken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiting.store(true, ordering: .releasing)
            woken.store(sync.deadline.wait(until: .after(.seconds(30), from: Clock.Continuous.now)), ordering: .releasing)
            sync.unlock()
        }

        while !waiting.load(ordering: .acquiring) { Kernel.Thread.yield() }
        sync.lock()
        sync.deadline.signal()
        sync.unlock()
        try handle.join()

        #expect(woken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `a counted wait on one condition counts and answers on that condition alone`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<2>()
        let waiting = Atomic<Bool>(false)
        let woken = Atomic<Bool>(false)

        let handle = try Kernel.Thread.spawn {
            sync.lock()
            waiting.store(true, ordering: .releasing)
            woken.store(sync.counted.wait(condition: 1, timeout: .seconds(30)), ordering: .releasing)
            sync.unlock()
        }

        while !waiting.load(ordering: .acquiring) { Kernel.Thread.yield() }
        sync.lock()
        #expect(sync.waiters(condition: 0) == 0)
        #expect(sync.waiters(condition: 1) == 1)
        #expect(!sync.counted.broadcast(condition: 0))
        #expect(sync.counted.broadcast(condition: 1))
        sync.unlock()
        try handle.join()

        #expect(woken.load(ordering: .acquiring) == true)
    }

    @Test(.hang)
    func `the waiters can be counted without holding the lock`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let handle = try Kernel.Thread.spawn {
            sync.lock()
            sync.counted.wait(condition: 0)
            sync.unlock()
        }

        while sync.waiters(condition: 0) == 0 { Kernel.Thread.yield() }
        sync.lock()
        sync.signal(condition: 0)
        sync.unlock()
        try handle.join()

        #expect(sync.waiters(condition: 0) == 0)
    }

    @Test(.hang)
    func `synchronize lets one thread in at a time`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        #expect(try Overlaps.count { overlaps in sync.synchronize { overlaps.pass() } } == 0)
    }

    @Test(.hang)
    func `lock lets one thread in until unlock`() throws {
        // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
        let sync = Synchronizer.Blocking<1>()
        let count = try Overlaps.count { overlaps in
            sync.lock()
            overlaps.pass()
            sync.unlock()
        }
        #expect(count == 0)
    }
}
