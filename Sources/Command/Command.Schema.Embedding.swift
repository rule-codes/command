extension Command.Schema {
    @usableFromInline
    internal struct Embedding<Root: Sendable, G: Sendable & Equatable>: Command.Schema
            .Visitor
    {
        @usableFromInline
        internal let keyPath: any WritableKeyPath<Root, G> & Sendable

        @usableFromInline
        internal var positionals: [Command.Schema.Parser<Root>.Entry.Positional] = []

        @usableFromInline
        internal var positionalMany: Command.Schema.Parser<Root>.Entry.Positional.Many?

        @usableFromInline
        internal var options: [Command.Schema.Parser<Root>.Entry.Option] = []

        @usableFromInline
        internal var optionManies: [Command.Schema.Parser<Root>.Entry.Option.Many] = []

        @usableFromInline
        internal var flags: [Command.Schema.Parser<Root>.Entry.Flag] = []

        @usableFromInline
        internal var flagCounts: [Command.Schema.Parser<Root>.Entry.Flag.Count] = []

        @usableFromInline
        internal var flagInverteds: [Command.Schema.Parser<Root>.Entry.Flag.Inverted] = []

        @usableFromInline
        internal var flagEnumerables: [Command.Schema.Parser<Root>.Entry.Flag.Enumerable] = []

        @usableFromInline
        internal init(keyPath: any WritableKeyPath<Root, G> & Sendable) {
            self.keyPath = keyPath
        }
    }
}

extension Command.Schema.Embedding {
    @usableFromInline
    internal typealias Failure = Command.Error

    @usableFromInline
    internal mutating func visit<V: Sendable & Equatable>(
        positional: Command.Positional<G, V>
    ) throws(Command.Error) {
        let outer = keyPath
        let inner = positional.keyPath
        let parse = positional.parse
        positionals.append(
            Command.Schema.Parser<Root>.Entry.Positional(
                name: positional.declaration.name,
                apply: { value, root in
                    guard let parsed = parse(value) else { return false }
                    var fragment = root[keyPath: outer]
                    fragment[keyPath: inner] = parsed
                    root[keyPath: outer] = fragment
                    return true
                }
            )
        )
    }

    @usableFromInline
    internal mutating func visit<V: Sendable & Equatable>(
        positionalMany: Command.Positional<G, V>.Many
    ) throws(Command.Error) {
        guard self.positionalMany == nil else {
            throw .validationFailed(
                reason: "OptionGroup declares more than one Command.Positional.Many; "
                    + "at most one array-positional is permitted per schema."
            )
        }
        let outer = keyPath
        let inner = positionalMany.keyPath
        let parse = positionalMany.parse
        self.positionalMany = Command.Schema.Parser<Root>.Entry.Positional.Many(
            name: positionalMany.declaration.name,
            arity: positionalMany.declaration.arity,
            append: { value, root in
                guard let parsed = parse(value) else { return false }
                var fragment = root[keyPath: outer]
                fragment[keyPath: inner].append(parsed)
                root[keyPath: outer] = fragment
                return true
            },
            count: { root in
                root[keyPath: outer][keyPath: inner].count
            }
        )
    }

    @usableFromInline
    internal mutating func visit<V: Sendable & Equatable>(
        option: Command.Option<G, V>
    ) throws(Command.Error) {
        let outer = keyPath
        let inner = option.keyPath
        let parse = option.parse
        options.append(
            Command.Schema.Parser<Root>.Entry.Option(
                name: option.declaration.name,
                apply: { value, root in
                    guard let parsed = parse(value) else { return false }
                    var fragment = root[keyPath: outer]
                    fragment[keyPath: inner] = parsed
                    root[keyPath: outer] = fragment
                    return true
                },
                environment: option.declaration.environment.map { Argument.Environment.Variable.Name($0) }
            )
        )
    }

    @usableFromInline
    internal mutating func visit<V: Sendable & Equatable>(
        optionMany: Command.Option<G, V>.Many
    ) throws(Command.Error) {
        let outer = keyPath
        let inner = optionMany.keyPath
        let parse = optionMany.parse
        optionManies.append(
            Command.Schema.Parser<Root>.Entry.Option.Many(
                name: optionMany.declaration.name,
                arity: optionMany.declaration.arity,
                append: { value, root in
                    guard let parsed = parse(value) else { return false }
                    var fragment = root[keyPath: outer]
                    fragment[keyPath: inner].append(parsed)
                    root[keyPath: outer] = fragment
                    return true
                },
                count: { root in
                    root[keyPath: outer][keyPath: inner].count
                }
            )
        )
    }

    @usableFromInline
    internal mutating func visit(flag: Command.Flag<G>) throws(Command.Error) {
        let outer = keyPath
        let inner = flag.keyPath
        flags.append(
            Command.Schema.Parser<Root>.Entry.Flag(
                name: flag.declaration.name,
                apply: { root in
                    var fragment = root[keyPath: outer]
                    fragment[keyPath: inner] = true
                    root[keyPath: outer] = fragment
                }
            )
        )
    }

    @usableFromInline
    internal mutating func visit(
        flagCount: Command.Flag<G>.Count
    ) throws(Command.Error) {
        let outer = keyPath
        let inner = flagCount.keyPath
        flagCounts.append(
            Command.Schema.Parser<Root>.Entry.Flag.Count(
                name: flagCount.declaration.name,
                increment: { root in
                    var fragment = root[keyPath: outer]
                    fragment[keyPath: inner] += 1
                    root[keyPath: outer] = fragment
                }
            )
        )
    }

    @usableFromInline
    internal mutating func visit(
        flagInverted: Command.Flag<G>.Inverted
    ) throws(Command.Error) {
        let outer = keyPath
        let inner = flagInverted.keyPath
        flagInverteds.append(
            Command.Schema.Parser<Root>.Entry.Flag.Inverted(
                positive: flagInverted.positive,
                negative: flagInverted.negative,
                apply: { value, root in
                    var fragment = root[keyPath: outer]
                    fragment[keyPath: inner] = value
                    root[keyPath: outer] = fragment
                }
            )
        )
    }

    @usableFromInline
    internal mutating func visit<E: Argument.Flag.Enumerable>(
        flagEnumerable: Command.Flag<G>.Enumerable<E>
    ) throws(Command.Error) {
        let outer = keyPath
        let inner = flagEnumerable.keyPath
        var casesByLongName: [String: @Sendable (inout Root) -> Void] = [:]
        for value in E.allCases {
            let name = E.name(for: value).string
            let captured = value
            casesByLongName[name] = { root in
                var fragment = root[keyPath: outer]
                fragment[keyPath: inner] = captured
                root[keyPath: outer] = fragment
            }
        }
        flagEnumerables.append(
            Command.Schema.Parser<Root>.Entry.Flag.Enumerable(
                casesByLongName: casesByLongName
            )
        )
    }

    @usableFromInline
    internal mutating func visit(
        subcommandGroup: Command.Subcommand.Group<G>
    ) throws(Command.Error) {
        throw .validationFailed(
            reason: "Command.Group cannot contain a Command.Subcommand.Group; "
                + "declare the subcommand group at the parent command's schema."
        )
    }

    @usableFromInline
    internal mutating func visit<H: Sendable & Equatable>(
        optionGroup nested: Command.Group<G, H>
    ) throws(Command.Error) {
        var inner = Command.Schema.Embedding<G, H>(
            keyPath: nested.keyPath
        )
        try nested.schema.accept(&inner)
        let outer = keyPath
        for entry in inner.positionals {
            let innerApply = entry.apply
            positionals.append(
                Command.Schema.Parser<Root>.Entry.Positional(
                    name: entry.name,
                    apply: { value, root in
                        var fragment = root[keyPath: outer]
                        let success = innerApply(value, &fragment)
                        root[keyPath: outer] = fragment
                        return success
                    }
                )
            )
        }
        if let manyEntry = inner.positionalMany {
            guard self.positionalMany == nil else {
                throw .validationFailed(
                    reason: "Nested OptionGroup declares more than one "
                        + "Command.Positional.Many; at most one array-positional "
                        + "is permitted per schema."
                )
            }
            let innerAppend = manyEntry.append
            let innerCount = manyEntry.count
            self.positionalMany = Command.Schema.Parser<Root>.Entry.Positional.Many(
                name: manyEntry.name,
                arity: manyEntry.arity,
                append: { value, root in
                    var fragment = root[keyPath: outer]
                    let success = innerAppend(value, &fragment)
                    root[keyPath: outer] = fragment
                    return success
                },
                count: { root in
                    innerCount(root[keyPath: outer])
                }
            )
        }
        for entry in inner.options {
            let innerApply = entry.apply
            options.append(
                Command.Schema.Parser<Root>.Entry.Option(
                    name: entry.name,
                    apply: { value, root in
                        var fragment = root[keyPath: outer]
                        let success = innerApply(value, &fragment)
                        root[keyPath: outer] = fragment
                        return success
                    },
                    environment: entry.environment
                )
            )
        }
        for entry in inner.optionManies {
            let innerAppend = entry.append
            let innerCount = entry.count
            optionManies.append(
                Command.Schema.Parser<Root>.Entry.Option.Many(
                    name: entry.name,
                    arity: entry.arity,
                    append: { value, root in
                        var fragment = root[keyPath: outer]
                        let success = innerAppend(value, &fragment)
                        root[keyPath: outer] = fragment
                        return success
                    },
                    count: { root in
                        innerCount(root[keyPath: outer])
                    }
                )
            )
        }
        for entry in inner.flags {
            let innerApply = entry.apply
            flags.append(
                Command.Schema.Parser<Root>.Entry.Flag(
                    name: entry.name,
                    apply: { root in
                        var fragment = root[keyPath: outer]
                        innerApply(&fragment)
                        root[keyPath: outer] = fragment
                    }
                )
            )
        }
        for entry in inner.flagCounts {
            let innerIncrement = entry.increment
            flagCounts.append(
                Command.Schema.Parser<Root>.Entry.Flag.Count(
                    name: entry.name,
                    increment: { root in
                        var fragment = root[keyPath: outer]
                        innerIncrement(&fragment)
                        root[keyPath: outer] = fragment
                    }
                )
            )
        }
        for entry in inner.flagInverteds {
            let innerApply = entry.apply
            flagInverteds.append(
                Command.Schema.Parser<Root>.Entry.Flag.Inverted(
                    positive: entry.positive,
                    negative: entry.negative,
                    apply: { value, root in
                        var fragment = root[keyPath: outer]
                        innerApply(value, &fragment)
                        root[keyPath: outer] = fragment
                    }
                )
            )
        }
        for entry in inner.flagEnumerables {
            let innerCases = entry.casesByLongName
            var rewrappedCases: [String: @Sendable (inout Root) -> Void] = [:]
            for (name, innerApply) in innerCases {
                rewrappedCases[name] = { root in
                    var fragment = root[keyPath: outer]
                    innerApply(&fragment)
                    root[keyPath: outer] = fragment
                }
            }
            flagEnumerables.append(
                Command.Schema.Parser<Root>.Entry.Flag.Enumerable(
                    casesByLongName: rewrappedCases
                )
            )
        }
    }
}
