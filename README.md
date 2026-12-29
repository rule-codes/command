# command

Use this package when you write a command-line tool and want argv parsed into a struct you own, with help text generated from the same declaration.

Class: composition.

Licence: AGPL 3.0 only, or the [commercial licence](https://rule.codes/licence), from €2,000 a year.

## Install

- `.package(url: "https://github.com/rule-codes/command", branch: "main")`
- `.product(name: "Command", package: "command")`
- `.product(name: "Command Interface", package: "command")`, which needs `traits: ["Interface"]` on the `.package` line

Module `Command` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Async` here has the same name as the one of vapor/core; to use both, write:

`.product(name: "Async", package: "core", moduleAliases: ["Async": "VaporAsync"])`

Module `Either` here has the same name as the one of pointfreeco/swift-prelude; to use both, write:

`.product(name: "Either", package: "swift-prelude", moduleAliases: ["Either": "PointFreeEither"])`

Module `Path` here has the same name as the one of mxcl/path.swift; to use both, write:

`.product(name: "Path", package: "path.swift", moduleAliases: ["Path": "MXPath"])`

Module `Path` here has the same name as the one of mxcl/swift-sh, and no alias is known to build both into one app.

Module `Storage` here has the same name as the one of supabase/supabase-swift; to use both, write:

`.product(name: "Storage", package: "supabase-swift", moduleAliases: ["Storage": "SupabaseStorage"])`

Module `Tagged` here has the same name as the one of pointfreeco/swift-tagged; to use both, write:

`.product(name: "Tagged", package: "swift-tagged", moduleAliases: ["Tagged": "PointFreeTagged"])`

Module `XML` here has the same name as the one of apple/swift-mmio, and no alias is known to build both into one app.

## Products

- `Command` (library)
- `Command Interface` (library)

## Traits

- `Interface`

## Platforms

- macOS 27
- iOS 27
- tvOS 27
- watchOS 27
- visionOS 27

## Interface

### Command

- `Command` (enum)
- `Command.Builder` (enum)
- `Command.Completion` (enum)
- `Command.Completion.Node` (struct)
- `Command.Completion.Operand` (struct)
- `Command.Completion.Operand.Arity` (enum)
- `Command.Completion.Option` (struct)
- `Command.Completion.Script` (struct)
- `Command.Completion.Script.Body` (typealias)
- `Command.Completion.Script.Buffer` (typealias)
- `Command.Completion.Script.Failure` (typealias)
- `Command.Completion.Script.Output` (typealias)
- `Command.Completion.Shell` (enum)
- `Command.Completion.Value` (enum)
- `Command.Completion.Visitor` (struct)
- `Command.Completion.Visitor.Failure` (typealias)
- `Command.Configuration` (struct)
- `Command.Diagnostic` (enum)
- `Command.Error` (enum)
- `Command.Exit` (struct)
- `Command.Flag` (struct)
- `Command.Flag.BoundRoot` (typealias)
- `Command.Flag.Count` (struct)
- `Command.Flag.Enumerable` (struct)
- `Command.Flag.Enumerable.Root` (typealias)
- `Command.Flag.Inverted` (struct)
- `Command.Flag.Inverted.Inversion` (enum)
- `Command.Group` (struct)
- `Command.Help` (struct)
- `Command.Help.Body` (typealias)
- `Command.Help.Buffer` (typealias)
- `Command.Help.Failure` (typealias)
- `Command.Help.Output` (typealias)
- `Command.Help.Visitor` (struct)
- `Command.Help.Visitor.Failure` (typealias)
- `Command.Help.Visitor.Root` (typealias)
- `Command.Layout` (struct)
- `Command.Option` (struct)
- `Command.Option.Many` (struct)
- `Command.Positional` (struct)
- `Command.Positional.Many` (struct)
- `Command.Protocol` (protocol)
- `Command.Schema` (enum)
- `Command.Schema.Definition` (struct)
- `Command.Schema.Node` (protocol)
- `Command.Schema.Parser` (struct)
- `Command.Schema.Parser.Failure` (typealias)
- `Command.Schema.Visitor` (protocol)
- `Command.Subcommand` (enum)
- `Command.Subcommand.Binding` (protocol)
- `Command.Subcommand.Case` (struct)
- `Command.Subcommand.Group` (struct)
- `Command.Subcommand.Group.Builder` (enum)
- `Command.Tokenizer` (struct)

### Command_Interface

- `Command.Description` (struct)
- `Command.Field` (struct)
- `Command.Invocation` (struct)
- `Command.Members` (protocol)
- `Command.Operations` (protocol)
- `Command.Output` (enum)
- `Command.Parameter` (enum)
- `Command.Scope` (struct)
- `Command.Subcommand.Derived` (struct)
- `Command.Values` (struct)
