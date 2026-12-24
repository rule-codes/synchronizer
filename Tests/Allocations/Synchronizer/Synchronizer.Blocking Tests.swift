#if (os(macOS) || os(Linux)) && !DEBUG
    import Benchmark
    import Dispatch
    import Synchronization
    import Synchronizer
    import Testing

    #if canImport(Darwin)
        import Darwin
    #elseif canImport(Glibc)
        import Glibc
    #endif

    extension Allocations {
        @Test
        func `Synchronizer.Blocking.init()`() {
            Self.record("Synchronizer.Blocking.init()", expected: 3) {
                Benchmark.consume(Synchronizer.Blocking<1>())
            }
        }

        @Test
        func `Synchronizer.Blocking.lock()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.lock()", expected: 0) {
                sync.lock()
                sync.unlock()
            }
        }

        @Test
        func `Synchronizer.Blocking.unlock()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.unlock()", expected: 0) {
                sync.lock()
                sync.unlock()
            }
        }

        @Test
        func `Synchronizer.Blocking.synchronize(_:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.synchronize(_:)", expected: 0) {
                Benchmark.consume(sync.synchronize { 1 })
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.wait(condition:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            waking(sync) {
                Self.record("Synchronizer.Blocking.wait(condition:)", expected: 0) {
                    sync.lock()
                    sync.wait(condition: .zero)
                    sync.unlock()
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.wait(condition:timeout:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.wait(condition:timeout:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.wait(condition: .zero, timeout: .zero))
                sync.unlock()
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.wait(condition:until:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
            Self.record("Synchronizer.Blocking.wait(condition:until:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.wait(condition: .zero, until: deadline))
                sync.unlock()
            }
        }

        @Test
        func `Synchronizer.Blocking.signal(condition:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.signal(condition:)", expected: 0) {
                sync.signal(condition: .zero)
            }
        }

        @Test
        func `Synchronizer.Blocking.broadcast(condition:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.broadcast(condition:)", expected: 0) {
                sync.broadcast(condition: .zero)
            }
        }

        @Test
        func `Synchronizer.Blocking.waiters(condition:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.waiters(condition:)", expected: 0) {
                Benchmark.consume(sync.waiters(condition: .zero))
            }
        }

        @Test
        func `Synchronizer.Blocking.broadcast`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.broadcast", expected: 0) {
                Benchmark.consume(sync.broadcast)
            }
        }

        @Test
        func `Synchronizer.Blocking.Broadcast.all()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Broadcast.all()", expected: 0) {
                sync.broadcast.all()
            }
        }

        @Test
        func `Synchronizer.Blocking.counted`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.counted", expected: 0) {
                Benchmark.consume(sync.counted)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Counted.wait(condition:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            waking(sync) {
                Self.record("Synchronizer.Blocking.Counted.wait(condition:)", expected: 0) {
                    sync.lock()
                    sync.counted.wait(condition: .zero)
                    sync.unlock()
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Counted.wait(condition:timeout:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.Counted.wait(condition:timeout:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.counted.wait(condition: .zero, timeout: .zero))
                sync.unlock()
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Counted.wait(condition:until:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
            Self.record("Synchronizer.Blocking.Counted.wait(condition:until:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.counted.wait(condition: .zero, until: deadline))
                sync.unlock()
            }
        }

        @Test
        func `Synchronizer.Blocking.Counted.signal(condition:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.Counted.signal(condition:)", expected: 0) {
                Benchmark.consume(sync.counted.signal(condition: .zero))
            }
        }

        @Test
        func `Synchronizer.Blocking.Counted.broadcast(condition:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<1>()
            Self.record("Synchronizer.Blocking.Counted.broadcast(condition:)", expected: 0) {
                Benchmark.consume(sync.counted.broadcast(condition: .zero))
            }
        }

        @Test
        func `Synchronizer.Blocking.worker`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.worker", expected: 0) {
                Benchmark.consume(sync.worker)
            }
        }

        @Test
        func `Synchronizer.Blocking.deadline`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.deadline", expected: 0) {
                Benchmark.consume(sync.deadline)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Channel.wait()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            waking(sync) {
                Self.record("Synchronizer.Blocking.Channel.wait()", expected: 0) {
                    sync.lock()
                    sync.worker.wait()
                    sync.unlock()
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Channel.wait(timeout:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.wait(timeout:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.worker.wait(timeout: .zero))
                sync.unlock()
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Channel.wait(until:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
            Self.record("Synchronizer.Blocking.Channel.wait(until:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.worker.wait(until: deadline))
                sync.unlock()
            }
        }

        @Test
        func `Synchronizer.Blocking.Channel.signal()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.signal()", expected: 0) {
                sync.worker.signal()
            }
        }

        @Test
        func `Synchronizer.Blocking.Channel.broadcast()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.broadcast()", expected: 0) {
                sync.worker.broadcast()
            }
        }

        @Test
        func `Synchronizer.Blocking.Channel.waiters`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.waiters", expected: 0) {
                Benchmark.consume(sync.worker.waiters)
            }
        }

        @Test
        func `Synchronizer.Blocking.Channel.counted`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.counted", expected: 0) {
                Benchmark.consume(sync.worker.counted)
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Channel.Counted.wait()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            waking(sync) {
                Self.record("Synchronizer.Blocking.Channel.Counted.wait()", expected: 0) {
                    sync.lock()
                    sync.worker.counted.wait()
                    sync.unlock()
                }
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Channel.Counted.wait(timeout:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.Counted.wait(timeout:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.worker.counted.wait(timeout: .zero))
                sync.unlock()
            }
        }

        @Test(.timeLimit(.minutes(1)))
        func `Synchronizer.Blocking.Channel.Counted.wait(until:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            let deadline = Clock.Continuous.Deadline.at(Clock.Continuous.now)
            Self.record("Synchronizer.Blocking.Channel.Counted.wait(until:)", expected: 0) {
                sync.lock()
                Benchmark.consume(sync.worker.counted.wait(until: deadline))
                sync.unlock()
            }
        }

        @Test
        func `Synchronizer.Blocking.Channel.Counted.signal()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.Counted.signal()", expected: 0) {
                Benchmark.consume(sync.worker.counted.signal())
            }
        }

        @Test
        func `Synchronizer.Blocking.Channel.Counted.broadcast()`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let sync = Synchronizer.Blocking<2>()
            Self.record("Synchronizer.Blocking.Channel.Counted.broadcast()", expected: 0) {
                Benchmark.consume(sync.worker.counted.broadcast())
            }
        }

        @Test
        func `Synchronizer.Owning.init(_:)`() {
            // CEILING: An owning lock holds itself, its mutex and each of its two conditions: four allocations.
            Self.record("Synchronizer.Owning.init(_:)", expected: 4) {
                Benchmark.consume(Synchronizer.Owning<2, Int>(1))
            }
        }

        @Test
        func `Synchronizer.Erased.init(_:)`() {
            Self.record("Synchronizer.Erased.init(_:)", expected: 4) {
                Benchmark.consume(Synchronizer.Erased(Synchronizer.Blocking<1>()))
            }
        }

        @Test
        func `Synchronizer.Erased.init(consuming:)`() {
            Self.record("Synchronizer.Erased.init(consuming:)", expected: 4) {
                Benchmark.consume(Synchronizer.Erased(consuming: Synchronizer.Blocking<1>()))
            }
        }

        @Test
        func `Synchronizer.Erased.synchronize(_:)`() {
            // SAFETY: this lock is what the test exercises, so no actor or atomic can take its place.
            let erased = Synchronizer.Erased(Synchronizer.Blocking<1>())
            Self.record("Synchronizer.Erased.synchronize(_:)", expected: 0) {
                Benchmark.consume(erased.synchronize { 1 })
            }
        }
    }

    private func waking<let N: Int>(_ sync: Synchronizer.Blocking<N>, _ body: () -> Void) {
        let stop = Atomic<Bool>(false)
        let waker = DispatchGroup()
        DispatchQueue.global().async(group: waker) {
            while !stop.load(ordering: .acquiring) {
                sync.lock()
                sync.broadcast.all()
                sync.unlock()
                usleep(50)
            }
        }
        body()
        stop.store(true, ordering: .releasing)
        waker.wait()
    }
#endif
