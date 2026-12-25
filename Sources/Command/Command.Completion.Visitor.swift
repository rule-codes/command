public import Argument

extension Command.Completion {

    // UNFROZEN: visitor state that gains fields as the schema gains kinds of argument.
    public struct Visitor<Root: Sendable>: Command.Schema.Visitor, Sendable, Hashable, Equatable {

        var options: [Command.Completion.Option] = []

        var operands: [Command.Completion.Operand] = []

        var subcommands: [Command.Completion.Node] = []

        public init() {}
    }
}

extension Command.Completion.Visitor {

    public typealias Failure = Never

    public func node(
        configuration: Command.Configuration,
        name: String,
        aliases: [String] = [],
        abstract: String = ""
    ) -> Command.Completion.Node {
        var built = options
        built.append(
            Command.Completion.Option(spellings: ["-h", "--help"], abstract: "Show help information.")
        )
        if configuration.version != nil {
            built.append(Command.Completion.Option(spellings: ["--version"], abstract: "Show the version."))
        }
        return Command.Completion.Node(
            name: name,
            aliases: aliases,
            abstract: abstract.isEmpty ? configuration.abstract : abstract,
            options: built,
            operands: operands,
            subcommands: subcommands
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        positional: Command.Positional<Root, V>
    ) throws(Never) {
        operand(
            positional.completion ?? .derived(from: V.self),
            arity: .one,
            visibility: positional.declaration.visibility
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        positionalMany: Command.Positional<Root, V>.Many
    ) throws(Never) {
        operand(
            positionalMany.completion ?? .derived(from: V.self),
            arity: .many,
            visibility: positionalMany.declaration.visibility
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        option: Command.Option<Root, V>
    ) throws(Never) {
        append(
            option.declaration.name,
            abstract: option.declaration.help.abstract,
            value: option.completion ?? .derived(from: V.self),
            visibility: option.declaration.visibility
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        optionMany: Command.Option<Root, V>.Many
    ) throws(Never) {
        append(
            optionMany.declaration.name,
            abstract: optionMany.declaration.help.abstract,
            value: optionMany.completion ?? .derived(from: V.self),
            visibility: optionMany.declaration.visibility
        )
    }

    public mutating func visit(flag: Command.Flag<Root>) throws(Never) {
        append(
            flag.declaration.name,
            abstract: flag.declaration.help.abstract,
            value: nil,
            visibility: flag.declaration.visibility
        )
    }

    public mutating func visit(flagCount: Command.Flag<Root>.Count) throws(Never) {
        append(
            flagCount.declaration.name,
            abstract: flagCount.declaration.help.abstract,
            value: nil,
            visibility: flagCount.declaration.visibility
        )
    }

    public mutating func visit(flagInverted: Command.Flag<Root>.Inverted) throws(Never) {
        guard flagInverted.visibility == .visible else { return }
        for name in [flagInverted.positive, flagInverted.negative] {
            options.append(
                Command.Completion.Option(spellings: ["--" + name], abstract: flagInverted.help.abstract)
            )
        }
    }

    public mutating func visit<E: Argument.Flag.Enumerable>(
        flagEnumerable: Command.Flag<Root>.Enumerable<E>
    ) throws(Never) {
        guard flagEnumerable.visibility == .visible else { return }
        for value in E.allCases {
            options.append(
                Command.Completion.Option(
                    spellings: ["--" + E.name(for: value).string],
                    abstract: E.help(for: value).abstract
                )
            )
        }
    }

    public mutating func visit(subcommandGroup group: Command.Subcommand.Group<Root>) throws(Never) {
        for binding in group.bindings where binding.visibility == .visible {
            subcommands.append(binding.completion())
        }
    }

    public mutating func visit<G: Sendable & Equatable>(
        optionGroup: Command.Group<Root, G>
    ) throws(Never) {
        guard optionGroup.visibility == .visible else { return }
        var inner = Command.Completion.Visitor<G>()
        optionGroup.schema.accept(&inner)
        options += inner.options
        operands += inner.operands
        subcommands += inner.subcommands
    }

    private mutating func operand(
        _ value: Command.Completion.Value,
        arity: Command.Completion.Operand.Arity,
        visibility: Argument.Visibility
    ) {
        operands.append(
            Command.Completion.Operand(value: visibility == .visible ? value : .none, arity: arity)
        )
    }

    private mutating func append(
        _ name: Argument.Name,
        abstract: String,
        value: Command.Completion.Value?,
        visibility: Argument.Visibility
    ) {
        guard visibility == .visible else { return }
        var spellings: [String] = []
        if let short = name.short { spellings.append("-\(short.character)") }
        if let long = name.long { spellings.append("--" + long.string) }
        options.append(Command.Completion.Option(spellings: spellings, abstract: abstract, value: value))
    }
}
