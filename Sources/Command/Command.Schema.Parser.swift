internal import Environment
internal import Index
internal import Ordinal
internal import Tagged
internal import Text
public import Version

extension Command.Schema {

    // UNFROZEN: parser state that gains fields as the schema gains kinds of argument.
    public struct Parser<Root: Sendable>: Sendable {

        public var root: Root

        @usableFromInline
        internal var table: Command.Schema.Table<Root> = .init()

        @usableFromInline
        internal var filledOptionIndices: Set<Int> = []

        package let argv: [String]

        @usableFromInline
        internal let rootName: String

        package let version: Version.Opaque?

        public init(
            argv: [String],
            rootName: String,
            rootVersion: Version.Opaque? = nil,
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
        try table.visit(positional: positional)
    }

    public mutating func visit<V: Sendable & Equatable>(
        positionalMany: Command.Positional<Root, V>.Many
    ) throws(Command.Error) {
        try table.visit(positionalMany: positionalMany)
    }

    public mutating func visit<V: Sendable & Equatable>(
        option: Command.Option<Root, V>
    ) throws(Command.Error) {
        try table.visit(option: option)
    }

    public mutating func visit<V: Sendable & Equatable>(
        optionMany: Command.Option<Root, V>.Many
    ) throws(Command.Error) {
        try table.visit(optionMany: optionMany)
    }

    public mutating func visit(
        flag: Command.Flag<Root>
    ) throws(Command.Error) {
        try table.visit(flag: flag)
    }

    public mutating func visit(
        flagCount: Command.Flag<Root>.Count
    ) throws(Command.Error) {
        try table.visit(flagCount: flagCount)
    }

    public mutating func visit(
        flagInverted: Command.Flag<Root>.Inverted
    ) throws(Command.Error) {
        try table.visit(flagInverted: flagInverted)
    }

    public mutating func visit<E: Argument.Flag.Enumerable>(
        flagEnumerable: Command.Flag<Root>.Enumerable<E>
    ) throws(Command.Error) {
        try table.visit(flagEnumerable: flagEnumerable)
    }

    public mutating func visit(
        subcommandGroup group: Command.Subcommand.Group<Root>
    ) throws(Command.Error) {
        try table.visit(subcommandGroup: group)
    }

    public mutating func visit<G: Sendable & Equatable>(
        optionGroup: Command.Group<Root, G>
    ) throws(Command.Error) {
        try table.visit(optionGroup: optionGroup)
    }
}

extension Command.Schema.Parser {

    public mutating func finalize() throws(Command.Error) {

        if let group = table.subcommandGroup {
            guard
                table.positionals.isEmpty,
                table.positionalMany == nil,
                table.options.isEmpty,
                table.optionManies.isEmpty,
                table.flags.isEmpty,
                table.flagCounts.isEmpty,
                table.flagInverteds.isEmpty,
                table.flagEnumerables.isEmpty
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
    internal func validatePositionalManyArity() throws(Command.Error) {
        guard let many = table.positionalMany else { return }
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
        for many in table.optionManies {
            let count = many.count(root)
            try Self.checkArityBounds(
                arity: many.arity,
                count: count,
                name: many.name.spelling,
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
        for entry in table.options { if let long = entry.name.long { names.append(long.string) } }
        for entry in table.optionManies { if let long = entry.name.long { names.append(long.string) } }
        for entry in table.flags { if let long = entry.name.long { names.append(long.string) } }
        for entry in table.flagCounts { if let long = entry.name.long { names.append(long.string) } }
        for entry in table.flagInverteds {
            names.append(entry.positive)
            names.append(entry.negative)
        }
        for entry in table.flagEnumerables {
            for name in entry.casesByLongName.keys {
                names.append(name)
            }
        }
        names.append("help")
        if version != nil { names.append("version") }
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

            if !endOfOptions, element == "--version", let version {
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

            if !endOfOptions, element.hasPrefix("-"), let character = element.dropFirst().first {
                throw .unknownShortOption(
                    name: character,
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
                    var fullName = defaultBinding.name
                    if !rootName.isEmpty { fullName = "\(rootName) \(fullName)" }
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
