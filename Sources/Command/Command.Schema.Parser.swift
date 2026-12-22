internal import Environment
internal import Index
internal import Ordinal
internal import Standard_Library_Extensions
internal import Tagged
internal import Text

extension Command.Schema {

    // UNFROZEN: parser state that gains fields as the schema gains kinds of argument.
    public struct Parser<Root: Sendable>: Sendable {

        @usableFromInline
        internal let tokens: [Argument.Token]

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

        @usableFromInline
        internal let argv: [String]

        @usableFromInline
        internal let rootName: String

        @usableFromInline
        // swift-linter:disable:next raw concept
        // REASON: Command.Configuration.version, the text --version prints, as the program's author writes it; see Command.Configuration.
        internal let rootVersion: String

        @inlinable
        public init(tokens: [Argument.Token], root: Root) {
            self.tokens = tokens
            self.argv = []
            self.rootName = ""
            self.rootVersion = ""
            self.root = root
        }

        @inlinable
        public init(
            tokens: [Argument.Token],
            argv: [String],
            rootName: String,
            // swift-linter:disable:next raw concept
            // REASON: Command.Configuration.version, the text --version prints, as the program's author writes it; see Command.Configuration.
            rootVersion: String = "",
            root: Root
        ) {
            self.tokens = tokens
            self.argv = argv
            self.rootName = rootName
            self.rootVersion = rootVersion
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
            throw .validationFailed(
                reason: "Schema declares more than one Command.Positional.Many; "
                    + "at most one array-positional is permitted because "
                    + "greedy consumption is otherwise ambiguous."
            )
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

        var positionalCursor: Int = 0
        var index: Int = 0
        var afterEndOfOptions = false

        while index < tokens.count {
            let token = tokens[index]

            if afterEndOfOptions {

                switch token.kind {
                case .positional(let string):
                    try applyPositional(string: string, cursor: &positionalCursor, token: token)

                case .endOfOptions:

                    break

                default:

                    if case .value(let string) = token.kind {
                        try applyPositional(
                            string: string,
                            cursor: &positionalCursor,
                            token: token
                        )
                    }
                }
                index += 1
                continue
            }

            switch token.kind {
            case .endOfOptions:
                afterEndOfOptions = true
                index += 1

            case .long(let name):
                try applyLong(name: name, tokenIndex: &index, token: token)

            case .shortCluster(let cluster):

                if let firstChar = cluster.first,
                    firstChar.isASCII, firstChar.isNumber,
                    !hasShortBinding(for: firstChar),
                    (positionalCursor < positionals.count) || (positionalMany != nil)
                {

                    var positionalString = "-" + cluster
                    var advance = 1
                    if index + 1 < tokens.count,
                        case .value(let continuation) = tokens[index + 1].kind,
                        tokens[index + 1].range == token.range
                    {
                        positionalString += continuation
                        advance = 2
                    }
                    try applyPositional(
                        string: positionalString,
                        cursor: &positionalCursor,
                        token: token
                    )
                    index += advance
                    continue
                }
                try applyShortCluster(cluster: cluster, tokenIndex: &index, token: token)

            case .positional(let string):
                try applyPositional(string: string, cursor: &positionalCursor, token: token)
                index += 1

            case .value:

                if case .value(let string) = token.kind {
                    try applyPositional(string: string, cursor: &positionalCursor, token: token)
                }
                index += 1

            case .separator:

                index += 1
            }
        }

        try applyEnvironmentVariableFallbacks()

        for entry in positionals[positionalCursor...] where entry.minimum > 0 {
            throw .missingPositional(
                name: entry.name,
                position: endPosition()
            )
        }

        try validatePositionalManyArity()

        try validateOptionManyArities()
    }

    @usableFromInline
    internal mutating func applyEnvironmentVariableFallbacks() throws(Command.Error) {
        for (optionIndex, entry) in options.enumerated() {
            guard !filledOptionIndices.contains(optionIndex) else { continue }
            guard let (variable, value) = Self.firstEnvironmentValue(entry.environment) else { continue }
            guard entry.apply(value, &root) else {
                throw .invalidEnvironmentValue(
                    name: Self.publicName(for: entry.name),
                    environment: variable,
                    value: value
                )
            }
            filledOptionIndices.insert(optionIndex)
        }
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
    internal mutating func applyPositional(
        string: String,
        cursor: inout Int,
        token: Argument.Token
    ) throws(Command.Error) {

        if cursor < positionals.count {
            let entry = positionals[cursor]
            guard entry.apply(string, &root) else {
                throw .invalidValue(
                    name: entry.name,
                    value: string,
                    position: position(from: token)
                )
            }
            cursor += 1
            return
        }

        if let many = positionalMany {
            guard many.append(string, &root) else {
                throw .invalidValue(
                    name: many.name,
                    value: string,
                    position: position(from: token)
                )
            }
            return
        }

        if let last = positionals.last {
            throw .validationFailed(
                reason: "Expected at most 1 value(s) for positional '\(last.name)', got 2."
            )
        }

        throw .unexpectedPositional(
            value: string,
            position: position(from: token)
        )
    }

    @usableFromInline
    internal mutating func validatePositionalManyArity() throws(Command.Error) {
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
    internal mutating func validateOptionManyArities() throws(Command.Error) {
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

    @usableFromInline
    internal mutating func applyLong(
        name: String,
        tokenIndex: inout Int,
        token: Argument.Token
    ) throws(Command.Error) {

        if let optionIndex = options.firstIndex(where: { $0.name.long?.string == name }) {
            let option = options[optionIndex]
            let valueString = try consumeOptionValue(
                optionDisplay: "--\(name)",
                tokenIndex: &tokenIndex,
                token: token
            )
            guard option.apply(valueString, &root) else {
                throw .invalidValue(
                    name: "--\(name)",
                    value: valueString,
                    position: position(from: token)
                )
            }
            filledOptionIndices.insert(optionIndex)
            return
        }

        if let manyIndex = optionManies.firstIndex(where: { $0.name.long?.string == name }) {
            let many = optionManies[manyIndex]
            let valueString = try consumeOptionValue(
                optionDisplay: "--\(name)",
                tokenIndex: &tokenIndex,
                token: token
            )
            guard many.append(valueString, &root) else {
                throw .invalidValue(
                    name: "--\(name)",
                    value: valueString,
                    position: position(from: token)
                )
            }
            return
        }

        if let flagIndex = flags.firstIndex(where: { $0.name.long?.string == name }) {
            flags[flagIndex].apply(&root)
            tokenIndex += 1
            return
        }

        if let countIndex = flagCounts.firstIndex(where: { $0.name.long?.string == name }) {
            flagCounts[countIndex].increment(&root)
            tokenIndex += 1
            return
        }

        if let invertedIndex = flagInverteds.firstIndex(where: { $0.positive == name }) {
            flagInverteds[invertedIndex].apply(true, &root)
            tokenIndex += 1
            return
        }
        if let invertedIndex = flagInverteds.firstIndex(where: { $0.negative == name }) {
            flagInverteds[invertedIndex].apply(false, &root)
            tokenIndex += 1
            return
        }

        for entry in flagEnumerables {
            if let apply = entry.casesByLongName[name] {
                apply(&root)
                tokenIndex += 1
                return
            }
        }

        if name == "help" {
            throw .helpRequested
        }

        if name == "version", !rootVersion.isEmpty {
            throw .versionRequested(version: rootVersion)
        }

        let suggestion = self.suggestion(forLongOption: name)
        throw .unknownLongOption(
            name: "--\(name)",
            position: position(from: token),
            suggestion: suggestion
        )
    }

    @usableFromInline
    internal func consumeOptionValue(
        optionDisplay: String,
        tokenIndex: inout Int,
        token: Argument.Token
    ) throws(Command.Error) -> String {
        let valueIndex = tokenIndex + 1
        guard valueIndex < tokens.count else {
            throw .missingOptionValue(
                name: optionDisplay,
                position: position(from: token)
            )
        }
        let valueToken = tokens[valueIndex]
        switch valueToken.kind {
        case .value(let string):
            tokenIndex = valueIndex + 1
            return string

        case .positional(let string):

            tokenIndex = valueIndex + 1
            return string

        default:
            throw .missingOptionValue(
                name: optionDisplay,
                position: position(from: token)
            )
        }
    }

    @usableFromInline
    internal mutating func applyShortCluster(
        cluster: String,
        tokenIndex: inout Int,
        token: Argument.Token
    ) throws(Command.Error) {

        var effectiveCluster = cluster
        var spliceAdvance = 0
        if let firstChar = cluster.first,
            cluster.count == 1,
            tokenIndex + 1 < tokens.count,
            case .value(let continuation) = tokens[tokenIndex + 1].kind,
            tokens[tokenIndex + 1].range == token.range
        {
            let isValueOption =
                options.contains { $0.name.short?.character == firstChar }
                || optionManies.contains { $0.name.short?.character == firstChar }
            if !isValueOption {
                effectiveCluster = cluster + continuation
                spliceAdvance = 1
            }
        }

        if let firstChar = effectiveCluster.first, effectiveCluster.count == 1 {

            if let optionIndex = options.firstIndex(
                where: { $0.name.short?.character == firstChar }
            ) {
                let option = options[optionIndex]
                let valueString = try consumeOptionValue(
                    optionDisplay: "-\(firstChar)",
                    tokenIndex: &tokenIndex,
                    token: token
                )
                guard option.apply(valueString, &root) else {
                    throw .invalidValue(
                        name: "-\(firstChar)",
                        value: valueString,
                        position: position(from: token)
                    )
                }
                filledOptionIndices.insert(optionIndex)
                return
            }

            if let manyIndex = optionManies.firstIndex(
                where: { $0.name.short?.character == firstChar }
            ) {
                let many = optionManies[manyIndex]
                let valueString = try consumeOptionValue(
                    optionDisplay: "-\(firstChar)",
                    tokenIndex: &tokenIndex,
                    token: token
                )
                guard many.append(valueString, &root) else {
                    throw .invalidValue(
                        name: "-\(firstChar)",
                        value: valueString,
                        position: position(from: token)
                    )
                }
                return
            }

            if let flagIndex = flags.firstIndex(
                where: { $0.name.short?.character == firstChar }
            ) {
                flags[flagIndex].apply(&root)
                tokenIndex += 1
                return
            }

            if let countIndex = flagCounts.firstIndex(
                where: { $0.name.short?.character == firstChar }
            ) {
                flagCounts[countIndex].increment(&root)
                tokenIndex += 1
                return
            }

            if firstChar == "h" {
                throw .helpRequested
            }

            throw .unknownShortOption(
                name: firstChar,
                position: position(from: token)
            )
        }

        let indices = Indices(of: self)
        for character in effectiveCluster {
            if let flagIndex = indices.flagShort[character] {
                flags[flagIndex].apply(&root)
            } else if let countIndex = indices.countShort[character] {
                flagCounts[countIndex].increment(&root)
            } else {
                throw .unknownShortOption(
                    name: character,
                    position: position(from: token)
                )
            }
        }
        tokenIndex += 1 + spliceAdvance
    }

    @usableFromInline
    internal func position(from token: Argument.Token) -> Argument.Position {
        Argument.Position(
            argvIndex: Index<String>(Ordinal(UInt(argvIndex(of: token)))),
            byteOffset: .init(fromZero: token.range.start.retag(Byte.self))
        )
    }

    @usableFromInline
    internal func endPosition() -> Argument.Position {
        let byteCount = argv.reduce(0) { $0 + $1.utf8.count }
        return Argument.Position(
            argvIndex: Index<String>(Ordinal(UInt(argv.count))),
            byteOffset: .init(fromZero: Index<Byte>(Ordinal(UInt(byteCount))))
        )
    }

    @usableFromInline
    internal func argvIndex(of token: Argument.Token) -> Int {
        var elementStart = 0
        for (index, element) in argv.enumerated() {
            let elementEnd = elementStart + element.utf8.count
            let start = Text.Position(_unchecked: Ordinal(UInt(elementStart)))
            let end = Text.Position(_unchecked: Ordinal(UInt(elementEnd)))
            if token.range.isEmpty {
                if element.isEmpty, token.range.start == start { return index }
            } else if start <= token.range.start, token.range.start < end {
                return index
            }
            elementStart = elementEnd
        }
        return 0
    }

    @usableFromInline
    internal func hasShortBinding(for character: Character) -> Bool {
        if options.contains(where: { $0.name.short?.character == character }) { return true }
        if optionManies.contains(where: { $0.name.short?.character == character }) { return true }
        if flags.contains(where: { $0.name.short?.character == character }) { return true }
        if flagCounts.contains(where: { $0.name.short?.character == character }) { return true }
        return false
    }

    @usableFromInline
    internal func declaredLongOptionNames() -> [String] {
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
        if !rootVersion.isEmpty { names.append("version") }
        return names
    }

    @usableFromInline
    internal mutating func dispatchSubcommand(
        group: Entry.Subcommand
    ) throws(Command.Error) {

        let indices = Indices(of: self)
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

            if !endOfOptions, element == "--version", !rootVersion.isEmpty {
                throw .versionRequested(version: rootVersion)
            }

            if !endOfOptions, element.hasPrefix("--") {
                let trimmed = String(element.dropFirst(2))
                let (name, inlineValue): (String, String?) = {
                    if let eq = trimmed.firstIndex(of: "=") {
                        return (
                            String(trimmed[..<eq]), String(trimmed[trimmed.index(after: eq)...])
                        )
                    }
                    return (trimmed, nil)
                }()

                if let optionIndex = indices.optionLong[name] {
                    let option = options[optionIndex]
                    let valueString = try rootConsumeLongOptionValue(
                        name: "--\(name)",
                        inlineValue: inlineValue,
                        argvIndex: &argvIndex
                    )
                    guard option.apply(valueString, &root) else {
                        throw .invalidValue(
                            name: "--\(name)",
                            value: valueString,
                            position: .init(
                                argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                                byteOffset: .zero
                            )
                        )
                    }
                    filledOptionIndices.insert(optionIndex)
                    continue
                }

                if let manyIndex = indices.manyLong[name] {
                    let many = optionManies[manyIndex]
                    let valueString = try rootConsumeLongOptionValue(
                        name: "--\(name)",
                        inlineValue: inlineValue,
                        argvIndex: &argvIndex
                    )
                    guard many.append(valueString, &root) else {
                        throw .invalidValue(
                            name: "--\(name)",
                            value: valueString,
                            position: .init(
                                argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                                byteOffset: .zero
                            )
                        )
                    }
                    continue
                }

                if let flagIndex = indices.flagLong[name] {
                    flags[flagIndex].apply(&root)
                    argvIndex += 1
                    continue
                }

                if let countIndex = indices.countLong[name] {
                    flagCounts[countIndex].increment(&root)
                    argvIndex += 1
                    continue
                }

                if let invertedIndex = indices.invertedPositive[name] {
                    flagInverteds[invertedIndex].apply(true, &root)
                    argvIndex += 1
                    continue
                }
                if let invertedIndex = indices.invertedNegative[name] {
                    flagInverteds[invertedIndex].apply(false, &root)
                    argvIndex += 1
                    continue
                }

                var matchedEnumerable = false
                for entry in flagEnumerables {
                    if let apply = entry.casesByLongName[name] {
                        apply(&root)
                        argvIndex += 1
                        matchedEnumerable = true
                        break
                    }
                }
                if matchedEnumerable { continue }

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
                let cluster = String(element.dropFirst())
                if let firstChar = cluster.first, cluster.count == 1 {
                    if let optionIndex = indices.optionShort[firstChar] {
                        let option = options[optionIndex]
                        guard argvIndex + 1 < argv.count else {
                            throw .missingOptionValue(
                                name: "-\(firstChar)",
                                position: .init(
                                    argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                                    byteOffset: .zero
                                )
                            )
                        }
                        let valueString = argv[argvIndex + 1]
                        guard option.apply(valueString, &root) else {
                            throw .invalidValue(
                                name: "-\(firstChar)",
                                value: valueString,
                                position: .init(
                                    argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                                    byteOffset: .zero
                                )
                            )
                        }
                        filledOptionIndices.insert(optionIndex)
                        argvIndex += 2
                        continue
                    }
                    if let manyIndex = indices.manyShort[firstChar] {
                        let many = optionManies[manyIndex]
                        guard argvIndex + 1 < argv.count else {
                            throw .missingOptionValue(
                                name: "-\(firstChar)",
                                position: .init(
                                    argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                                    byteOffset: .zero
                                )
                            )
                        }
                        let valueString = argv[argvIndex + 1]
                        guard many.append(valueString, &root) else {
                            throw .invalidValue(
                                name: "-\(firstChar)",
                                value: valueString,
                                position: .init(
                                    argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                                    byteOffset: .zero
                                )
                            )
                        }
                        argvIndex += 2
                        continue
                    }
                    if let flagIndex = indices.flagShort[firstChar] {
                        flags[flagIndex].apply(&root)
                        argvIndex += 1
                        continue
                    }
                    if let countIndex = indices.countShort[firstChar] {
                        flagCounts[countIndex].increment(&root)
                        argvIndex += 1
                        continue
                    }
                    throw .unknownShortOption(
                        name: firstChar,
                        position: .init(
                            argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                            byteOffset: .zero
                        )
                    )
                }

                for character in cluster {
                    if let flagIndex = indices.flagShort[character] {
                        flags[flagIndex].apply(&root)
                    } else if let countIndex = indices.countShort[character] {
                        flagCounts[countIndex].increment(&root)
                    } else {
                        throw .unknownShortOption(
                            name: character,
                            position: .init(
                                argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                                byteOffset: .zero
                            )
                        )
                    }
                }
                argvIndex += 1
                continue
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

    @usableFromInline
    internal func rootConsumeLongOptionValue(
        name: String,
        inlineValue: String?,
        argvIndex: inout Int
    ) throws(Command.Error) -> String {
        if let inline = inlineValue {
            argvIndex += 1
            return inline
        }
        guard argvIndex + 1 < argv.count else {
            throw .missingOptionValue(
                name: name,
                position: .init(
                    argvIndex: Index<String>(Ordinal(UInt(argvIndex))),
                    byteOffset: .zero
                )
            )
        }
        let value = argv[argvIndex + 1]
        argvIndex += 2
        return value
    }
}

extension Command.Schema.Parser {

    @usableFromInline
    internal static func firstEnvironmentValue(
        _ variables: [Argument.Environment.Variable.Name]
    ) -> (Argument.Environment.Variable.Name, Swift.String)? {
        for variable in variables {
            do throws(Environment.Name.Error) {
                if let value = Environment.task.nonempty(try Environment.Name(variable.underlying)) {
                    return (variable, value)
                }
            } catch {
                continue
            }
        }
        return nil
    }
}

extension Command.Schema.Parser {

    internal func suggestion(forLongOption name: String) -> String? {
        closest(to: name, among: declaredLongOptionNames())
    }

    internal func suggestion(
        forSubcommand name: String,
        in group: Entry.Subcommand
    ) -> String? {
        closest(to: name, among: group.bindings.flatMap { [$0.name] + $0.aliases })
    }

    private func closest(to name: String, among declared: [String]) -> String? {
        let threshold = Swift.max(2, name.count / 3)
        return
            declared.lazy
            .map { (name: $0, distance: name.distance(levenshtein: $0)) }
            .filter { $0.distance <= threshold }
            .min { $0.distance < $1.distance }?
            .name
    }
}
