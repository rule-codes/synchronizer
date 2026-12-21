# synchronizer

Use this package when threads share state behind one lock and need to block until another thread signals, on one or more separate conditions.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/synchronizer", branch: "main")`
- `.product(name: "Synchronizer", package: "synchronizer")`

## Products

- `Synchronizer` (library)

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Synchronizer

- `Synchronizable` (protocol)
- `Synchronizer` (enum)
- `Synchronizer.Blocking` (class)
- `Synchronizer.Blocking.Broadcast` (struct)
- `Synchronizer.Blocking.Channel` (struct)
- `Synchronizer.Blocking.Channel.Counted` (struct)
- `Synchronizer.Blocking.Counted` (struct)
- `Synchronizer.Erased` (struct)
- `Synchronizer.Owning` (class)
- `Synchronizer.Protocol` (protocol)
