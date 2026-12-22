internal import Environment
internal import Index
internal import Ordinal
internal import Standard_Library_Extensions
internal import Tagged
internal import Text

extension Command.Schema {

    // UNFROZEN: parser state that gains fields as the schema gains kinds of argument.
    public struct Parser<Root: Sendable>: Sendable {

        public var root: Root

        @usableFromInline
        internal var positionals: [Entry.Positional] = []

        @usableFromInline
        internal var positionalMany: Entry.Positional.Many?

        @usableFromInline
        internal var options: [Entry.Option] = []

        @usableFromInline
        internal var optionManies: [Entry.Option.Many] = []

        @usableFromInline
        internal var filledOptionIndices: Set<Int> = []

        @usableFromInline
        internal var flags: [Entry.Flag] = []

        @usableFromInline
        internal var flagCounts: [Entry.Flag.Count] = []

        @usableFromInline
        internal var flagInverteds: [Entry.Flag.Inverted] = []

        @usableFromInline
        internal var flagEnumerables: [Entry.Flag.Enumerable] = []

        @usableFromInline
        internal var subcommandGroup: Entry.Subcommand?

        package let argv: [String]

        @usableFromInline
        internal let rootName: String

        // swift-linter:disable:next raw concept
        // REASON: Command.Configuration.version, the text --version prints, as the program's author writes it; see Command.Configuration.
        package let version: String

        public init(
            argv: [String],
            rootName: String,
            // swift-linter:disable:next raw concept
            // REASON: Command.Configuration.version, the text --version prints, as the program's author writes it; see Command.Configuration.
            rootVersion: String = "",
            root: Root
        ) throws(Command.Error) {
            try Command.Tokenizer().check(argv)
            self.argv = argv
            self.rootName = rootName
            self.version = rootVersion
            self.root = root
        }
    }
}

extension Command.Schema.Parser: Command.Schema.Visitor {

    public typealias Failure = Command.Error

    public mutating func visit<V: Sendable & Equatable>(
        positional: Command.Positional<Root, V>
    ) throws(Command.Error) {
        let keyPath = positional.keyPath
        let parse = positional.parse
        positionals.append(
            Entry.Positional(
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

    public mutating func visit<V: Sendable & Equatable>(
        positionalMany: Command.Positional<Root, V>.Many
    ) throws(Command.Error) {
        guard self.positionalMany == nil else {
            throw .repeatedPositionalMany
        }
        let keyPath = positionalMany.keyPath
        let parse = positionalMany.parse
        self.positionalMany = Entry.Positional.Many(
            name: positionalMany.declaration.name,
            arity: positionalMany.declaration.arity,
            append: { value, root in
                guard let parsed = parse(value) else { return false }
                root[keyPath: keyPath].append(parsed)
                return true
            },
            count: { root in
                root[keyPath: keyPath].count
            }
        )
    }

    public mutating func visit<V: Sendable & Equatable>(
        option: Command.Option<Root, V>
    ) throws(Command.Error) {
        let keyPath = option.keyPath
        let parse = option.parse
        options.append(
            Entry.Option(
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

    public mutating func visit<V: Sendable & Equatable>(
        optionMany: Command.Option<Root, V>.Many
    ) throws(Command.Error) {
        let keyPath = optionMany.keyPath
        let parse = optionMany.parse
        optionManies.append(
            Entry.Option.Many(
                name: optionMany.declaration.name,
                arity: optionMany.declaration.arity,
                append: { value, root in
                    guard let parsed = parse(value) else { return false }
                    root[keyPath: keyPath].append(parsed)
                    return true
                },
                count: { root in
                    root[keyPath: keyPath].count
                }
            )
        )
    }

    public mutating func visit(flag: Command.Flag<Root>) throws(Command.Error) {
        let keyPath = flag.keyPath
        flags.append(
            Entry.Flag(
                name: flag.declaration.name,
                apply: { root in
                    root[keyPath: keyPath] = true
                }
            )
        )
    }

    public mutating func visit(
        flagCount: Command.Flag<Root>.Count
    ) throws(Command.Error) {
        let keyPath = flagCount.keyPath
        flagCounts.append(
            Entry.Flag.Count(
                name: flagCount.declaration.name,
                increment: { root in
                    root[keyPath: keyPath] += 1
                }
            )
        )
    }

    public mutating func visit(
        flagInverted: Command.Flag<Root>.Inverted
    ) throws(Command.Error) {
        let keyPath = flagInverted.keyPath
        flagInverteds.append(
            Entry.Flag.Inverted(
                positive: flagInverted.positive,
                negative: flagInverted.negative,
                apply: { value, root in
                    root[keyPath: keyPath] = value
                }
            )
        )
    }

    public mutating func visit<E: Argument.Flag.Enumerable>(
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
            Entry.Flag.Enumerable(casesByLongName: casesByLongName)
        )
    }

    public mutating func visit(
        subcommandGroup group: Command.Subcommand.Group<Root>
    ) throws(Command.Error) {

        self.subcommandGroup = Entry.Subcommand(bindings: group.bindings)
    }

    public mutating func visit<G: Sendable & Equatable>(
        optionGroup: Command.Group<Root, G>
    ) throws(Command.Error) {

        var embedding = Command.Schema.Embedding<Root, G>(
            keyPath: optionGroup.keyPath
        )
        try optionGroup.schema.accept(&embedding)
        positionals.append(contentsOf: embedding.positionals)
        if let many = embedding.positionalMany {
            guard self.positionalMany == nil else {
                throw .validationFailed(
                    reason: "Schema declares more than one Command.Positional.Many "
                        + "(including via OptionGroup forwarding); at most one "
                        + "array-positional is permitted."
                )
            }
            self.positionalMany = many
        }
        options.append(contentsOf: embedding.options)
        optionManies.append(contentsOf: embedding.optionManies)
        flags.append(contentsOf: embedding.flags)
        flagCounts.append(contentsOf: embedding.flagCounts)
        flagInverteds.append(contentsOf: embedding.flagInverteds)
        flagEnumerables.append(contentsOf: embedding.flagEnumerables)
    }
}

extension Command.Schema.Parser {

    public mutating func finalize() throws(Command.Error) {

        if let group = subcommandGroup {
            guard
                positionals.isEmpty,
                positionalMany == nil,
                options.isEmpty,
                optionManies.isEmpty,
                flags.isEmpty,
                flagCounts.isEmpty,
                flagInverteds.isEmpty,
                flagEnumerables.isEmpty
            else {
                throw .validationFailed(
                    reason: "Schema declares a Command.Subcommand.Group together with "
                        + "root-level KeyPath-bound positional/option/flag declarations. "
                        + "Root-level values would be silently discarded when the matched "
                        + "subcommand's parse(subArgv:) replaces the root instance wholesale — "
                        + "Command.Subcommand.Binding.parse(subArgv:) has no way to thread the "
                        + "pre-dispatch root forward. Remove the root-level declarations, or "
                        + "move them into each subcommand's own schema, until a future Binding "
                        + "API revision can merge root-level state across dispatch."
                )
            }
            try dispatchSubcommand(group: group)
            return
        }

        try read()
    }

    @usableFromInline
    internal static func publicName(for name: Argument.Name) -> String {
        switch name {
        case .short(let short):
            return "-\(short.character)"

        case .long(let long):
            return "--\(long.string)"

        case .both(let short, let long):
            return "-\(short.character), --\(long.string)"
        }
    }

    @usableFromInline
    internal func validatePositionalManyArity() throws(Command.Error) {
        guard let many = positionalMany else { return }
        let count = many.count(root)
        try Self.checkArityBounds(
            arity: many.arity,
            count: count,
            name: many.name,
            kind: "positional"
        )
    }

    @usableFromInline
    internal func validateOptionManyArities() throws(Command.Error) {
        for many in optionManies {
            let count = many.count(root)
            try Self.checkArityBounds(
                arity: many.arity,
                count: count,
                name: Self.publicName(for: many.name),
                kind: "option"
            )
        }
    }

    @usableFromInline
    internal static func checkArityBounds(
        arity: Argument.Arity,
        count: Int,
        name: String,
        kind: String
    ) throws(Command.Error) {
        let observed = Cardinal(UInt(count))
        switch arity {
        case .exactly(let target):
            guard observed == target else {
                throw .validationFailed(
                    reason:
                        "Expected exactly \(target) value(s) for \(kind) '\(name)', got \(count)."
                )
            }

        case .atMost(let maximum):
            guard observed <= maximum else {
                throw .validationFailed(
                    reason:
                        "Expected at most \(maximum) value(s) for \(kind) '\(name)', got \(count)."
                )
            }

        case .atLeast(let minimum):
            guard observed >= minimum else {
                throw .validationFailed(
                    reason:
                        "Expected at least \(minimum) value(s) for \(kind) '\(name)', got \(count)."
                )
            }

        case .range(let range):
            guard range.contains(observed) else {
                throw .validationFailed(
                    reason: "Expected \(range.lowerBound)…\(range.upperBound) value(s) for \(kind) "
                        + "'\(name)', got \(count)."
                )
            }

        case .count:

            break
        }
    }

    package var longNames: [String] {
        var names: [String] = []
        for entry in options { if let long = entry.name.long { names.append(long.string) } }
        for entry in optionManies { if let long = entry.name.long { names.append(long.string) } }
        for entry in flags { if let long = entry.name.long { names.append(long.string) } }
        for entry in flagCounts { if let long = entry.name.long { names.append(long.string) } }
        for entry in flagInverteds {
            names.append(entry.positive)
            names.append(entry.negative)
        }
        for entry in flagEnumerables {
            for name in entry.casesByLongName.keys {
                names.append(name)
            }
        }
        names.append("help")
        if !version.isEmpty { names.append("version") }
        return names
    }

    @usableFromInline
    internal mutating func dispatchSubcommand(
        group: Entry.Subcommand
    ) throws(Command.Error) {

        var bindingsByName: [String: any Command.Subcommand.Binding<Root>] = [:]
        for binding in group.bindings {
            for name in [binding.name] + binding.aliases where bindingsByName[name] == nil {
                bindingsByName[name] = binding
            }
        }
        var argvIndex = 0
        var endOfOptions = false
        while argvIndex < argv.count {
            let element = argv[argvIndex]

            if !endOfOptions, element == "--" {
                endOfOptions = true
                argvIndex += 1
                continue
            }

            if !endOfOptions, element == "--help" || element == "-h" {
                throw .helpRequested
            }

            if !endOfOptions, element == "--version", !version.isEmpty {
                throw .versionRequested(version: version)
            }

            if !endOfOptions, element.hasPrefix("--") {
                let name = String(element.dropFirst(2).prefix { $0 != "=" })
                let suggestion = self.suggestion(forLongOption: name)
                throw .unknownLongOption(
                    name: "--\(name)",
                    position: .init(
                        argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                        byteOffset: .zero
                    ),
                    suggestion: suggestion
                )
            }

            if !endOfOptions, element.hasPrefix("-") && element.count >= 2 {
                throw .unknownShortOption(
                    name: element[element.index(after: element.startIndex)],
                    position: .init(
                        argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                        byteOffset: .zero
                    )
                )
            }

            let subcommandName = element
            let subArgv = Array(argv[(argvIndex + 1)...])

            guard
                let binding = bindingsByName[subcommandName]
            else {
                let suggestion = self.suggestion(
                    forSubcommand: subcommandName,
                    in: group
                )
                throw .unknownSubcommand(
                    name: subcommandName,
                    position: .init(
                        argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                        byteOffset: .zero
                    ),
                    suggestion: suggestion
                )
            }

            do throws(Command.Error) {
                root = try binding.parse(subArgv: subArgv)
                return
            } catch {
                switch error {
                case .helpRequested:
                    var rendered = ""
                    let fullName: String = {
                        if rootName.isEmpty { return binding.name }
                        return "\(rootName) \(binding.name)"
                    }()
                    binding.render(into: &rendered, titled: fullName)
                    throw .helpRequestedForSubcommand(
                        name: binding.name,
                        rendered: rendered
                    )

                default:
                    throw error
                }
            }
        }

        if let defaultBinding = group.bindings.first(where: \.isDefault) {
            do throws(Command.Error) {
                root = try defaultBinding.parse(subArgv: [])
                return
            } catch {
                switch error {
                case .helpRequested:
                    var rendered = ""
                    let fullName: String = {
                        if rootName.isEmpty { return defaultBinding.name }
                        return "\(rootName) \(defaultBinding.name)"
                    }()
                    defaultBinding.render(into: &rendered, titled: fullName)
                    throw .helpRequestedForSubcommand(
                        name: defaultBinding.name,
                        rendered: rendered
                    )

                default:
                    throw error
                }
            }
        }

        throw .missingSubcommand(available: group.bindings.map(\.name))
    }
}

extension Command.Schema.Parser {

    internal func suggestion(
        forSubcommand name: String,
        in group: Entry.Subcommand
    ) -> String? {
        Self.closest(to: name, among: group.bindings.flatMap { [$0.name] + $0.aliases })
    }
}
