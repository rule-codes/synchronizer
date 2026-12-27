import Synchronizer

enum Conditions<Value, let count: Int> {
    typealias Blocking = Synchronizer::Synchronizer.Blocking<count>
    typealias Owning = Synchronizer::Synchronizer.Owning<count, Value>
}
