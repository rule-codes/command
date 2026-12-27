extension Command.Schema {
    struct Table<Root: Sendable>: Command.Schema.Visitor, Sendable {
        let isGroup: Bool

        var positionals: [Command.Schema.Parser<Root>.Entry.Positional] = []

        var positionalMany: Command.Schema.Parser<Root>.Entry.Positional.Many?

        var options: [Command.Schema.Parser<Root>.Entry.Option] = []

        var optionManies: [Command.Schema.Parser<Root>.Entry.Option.Many] = []

        var flags: [Command.Schema.Parser<Root>.Entry.Flag] = []

        var flagCounts: [Command.Schema.Parser<Root>.Entry.Flag.Count] = []

        var flagInverteds: [Command.Schema.Parser<Root>.Entry.Flag.Inverted] = []

        var flagEnumerables: [Command.Schema.Parser<Root>.Entry.Flag.Enumerable] = []

        var subcommandGroup: Command.Schema.Parser<Root>.Entry.Subcommand?

        init(isGroup: Bool = false) {
            self.isGroup = isGroup
        }
    }
}

extension Command.Schema.Table {
    typealias Failure = Command.Error

    mutating func visit<V: Sendable & Equatable>(
        positional: Command.Positional<Root, V>
    ) throws(Command.Error) {
        let keyPath = positional.keyPath
        let parse = positional.parse
        positionals.append(
            Command.Schema.Parser<Root>.Entry.Positional(
                name: positional.declaration.name,
                arity: positional.declaration.arity,
                apply: { value, root in
                    guard let parsed = parse(value) else { return false }
                    root[keyPath: keyPath] = parsed
                    return true
                }
            )
        )
    }

    mutating func visit<V: Sendable & Equatable>(
        positionalMany: Command.Positional<Root, V>.Many
    ) throws(Command.Error) {
        guard self.positionalMany == nil else {
            guard isGroup else { throw .repeatedPositionalMany }
            throw .validationFailed(
                reason: "OptionGroup declares more than one Command.Positional.Many; "
                    + "at most one array-positional is permitted per schema."
            )
        }
        let keyPath = positionalMany.keyPath
        let parse = positionalMany.parse
        self.positionalMany = Command.Schema.Parser<Root>.Entry.Positional.Many(
            name: positionalMany.declaration.name,
            arity: positionalMany.declaration.arity,
            append: { value, root in
                guard let parsed = parse(value) else { return false }
                root[keyPath: keyPath].append(parsed)
                return true
            },
            count: { root in
                Cardinal(UInt(root[keyPath: keyPath].count))
            }
        )
    }

    mutating func visit<V: Sendable & Equatable>(
        option: Command.Option<Root, V>
    ) throws(Command.Error) {
        let keyPath = option.keyPath
        let parse = option.parse
        options.append(
            Command.Schema.Parser<Root>.Entry.Option(
                name: option.declaration.name,
                apply: { value, root in
                    guard let parsed = parse(value) else { return false }
                    root[keyPath: keyPath] = parsed
                    return true
                },
                environment: option.declaration.environment.map { Argument.Environment.Variable.Name($0) }
            )
        )
    }

    mutating func visit<V: Sendable & Equatable>(
        optionMany: Command.Option<Root, V>.Many
    ) throws(Command.Error) {
        let keyPath = optionMany.keyPath
        let parse = optionMany.parse
        optionManies.append(
            Command.Schema.Parser<Root>.Entry.Option.Many(
                name: optionMany.declaration.name,
                arity: optionMany.declaration.arity,
                append: { value, root in
                    guard let parsed = parse(value) else { return false }
                    root[keyPath: keyPath].append(parsed)
                    return true
                },
                count: { root in
                    Cardinal(UInt(root[keyPath: keyPath].count))
                }
            )
        )
    }

    mutating func visit(flag: Command.Flag<Root>) throws(Command.Error) {
        let keyPath = flag.keyPath
        flags.append(
            Command.Schema.Parser<Root>.Entry.Flag(
                name: flag.declaration.name,
                apply: { root in
                    root[keyPath: keyPath] = true
                }
            )
        )
    }

    mutating func visit(
        flagCount: Command.Flag<Root>.Count
    ) throws(Command.Error) {
        let keyPath = flagCount.keyPath
        flagCounts.append(
            Command.Schema.Parser<Root>.Entry.Flag.Count(
                name: flagCount.declaration.name,
                increment: { root in
                    let (count, isOverflow) = root[keyPath: keyPath].addingReportingOverflow(1)
                    guard !isOverflow else { return false }
                    root[keyPath: keyPath] = count
                    return true
                }
            )
        )
    }

    mutating func visit(
        flagInverted: Command.Flag<Root>.Inverted
    ) throws(Command.Error) {
        let keyPath = flagInverted.keyPath
        flagInverteds.append(
            Command.Schema.Parser<Root>.Entry.Flag.Inverted(
                positive: flagInverted.positive,
                negative: flagInverted.negative,
                apply: { value, root in
                    root[keyPath: keyPath] = value
                }
            )
        )
    }

    mutating func visit<E: Argument.Flag.Enumerable>(
        flagEnumerable: Command.Flag<Root>.Enumerable<E>
    ) throws(Command.Error) {
        let keyPath = flagEnumerable.keyPath
        var casesByLongName: [String: @Sendable (inout Root) -> Void] = [:]
        for value in E.allCases {
            let name = E.name(for: value).string
            let captured = value
            casesByLongName[name] = { root in
                root[keyPath: keyPath] = captured
            }
        }
        flagEnumerables.append(
            Command.Schema.Parser<Root>.Entry.Flag.Enumerable(
                casesByLongName: casesByLongName
            )
        )
    }

    mutating func visit(
        subcommandGroup group: Command.Subcommand.Group<Root>
    ) throws(Command.Error) {
        guard !isGroup else {
            throw .validationFailed(
                reason: "Command.Group cannot contain a Command.Subcommand.Group; "
                    + "declare the subcommand group at the parent command's schema."
            )
        }
        let defaults = group.bindings.filter(\.isDefault)
        guard defaults.count <= 1 else {
            throw .validationFailed(
                reason: "Command.Subcommand.Group declares more than one default subcommand: "
                    + defaults.map(\.name).joined(separator: ", ")
                    + "; at most one is permitted per group."
            )
        }
        self.subcommandGroup = Command.Schema.Parser<Root>.Entry.Subcommand(bindings: group.bindings)
    }

    mutating func visit<G: Sendable & Equatable>(
        optionGroup: Command.Group<Root, G>
    ) throws(Command.Error) {
        var inner = Command.Schema.Table<G>(isGroup: true)
        try optionGroup.schema.accept(&inner)
        try append(inner, at: optionGroup.keyPath)
    }
}

extension Command.Schema.Table {
    private mutating func append<G>(
        _ inner: Command.Schema.Table<G>,
        at keyPath: any WritableKeyPath<Root, G> & Sendable
    ) throws(Command.Error) {
        positionals += inner.positionals.map { entry in
            .init(
                name: entry.name,
                arity: entry.arity,
                apply: { value, root in entry.apply(value, &root[keyPath: keyPath]) }
            )
        }
        if let entry = inner.positionalMany {
            guard positionalMany == nil else {
                let reason =
                    isGroup
                    ? "Nested OptionGroup declares more than one Command.Positional.Many; "
                        + "at most one array-positional is permitted per schema."
                    : "Schema declares more than one Command.Positional.Many "
                        + "(including via OptionGroup forwarding); at most one "
                        + "array-positional is permitted."
                throw .validationFailed(reason: reason)
            }
            positionalMany = .init(
                name: entry.name,
                arity: entry.arity,
                append: { value, root in entry.append(value, &root[keyPath: keyPath]) },
                count: { root in entry.count(root[keyPath: keyPath]) }
            )
        }
        options += inner.options.map { entry in
            .init(
                name: entry.name,
                apply: { value, root in entry.apply(value, &root[keyPath: keyPath]) },
                environment: entry.environment
            )
        }
        optionManies += inner.optionManies.map { entry in
            .init(
                name: entry.name,
                arity: entry.arity,
                append: { value, root in entry.append(value, &root[keyPath: keyPath]) },
                count: { root in entry.count(root[keyPath: keyPath]) }
            )
        }
        flags += inner.flags.map { entry in
            .init(name: entry.name, apply: { root in entry.apply(&root[keyPath: keyPath]) })
        }
        flagCounts += inner.flagCounts.map { entry in
            .init(name: entry.name, increment: { root in entry.increment(&root[keyPath: keyPath]) })
        }
        flagInverteds += inner.flagInverteds.map { entry in
            .init(
                positive: entry.positive,
                negative: entry.negative,
                apply: { value, root in entry.apply(value, &root[keyPath: keyPath]) }
            )
        }
        flagEnumerables += inner.flagEnumerables.map { entry in
            .init(
                casesByLongName: entry.casesByLongName.mapValues { apply in
                    { @Sendable root in apply(&root[keyPath: keyPath]) }
                }
            )
        }
    }
}
