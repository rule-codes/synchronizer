# synchronizer

Use this package when threads share state behind one lock and need to block until another thread signals, on one or more separate conditions.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €1,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/synchronizer", branch: "main")`
- `.product(name: "Synchronizer", package: "synchronizer")`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Lazy` here has the same name as the one of guillermomuntaner/Burritos; to use both, write:

`.product(name: "Burritos", package: "Burritos", moduleAliases: ["Lazy": "BurritosLazy"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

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
