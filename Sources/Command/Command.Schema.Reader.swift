package import Argument
internal import Cardinal
internal import Environment
internal import Index
internal import Ordinal
internal import Tagged
internal import Text

extension Command.Schema {

    package protocol Reader {

        var argv: [String] { get }

        // swift-linter:disable:next raw concept
        // REASON: Command.Configuration.version, the text --version prints, as the program's author writes it; see Command.Configuration.
        var version: String { get }

        var longNames: [String] { get }

        func option(long name: String) -> Binding?

        func option(short character: Character) -> Binding?

        func flag(long name: String) -> Binding?

        func flag(short character: Character) -> Binding?

        func positional(at place: Int) -> Binding?

        func positional(missingFrom place: Int) -> Binding?

        func name(of binding: Binding) -> String

        mutating func store(_ text: String, in binding: Binding) -> Bool

        mutating func set(_ binding: Binding)

        mutating func fill() throws(Command.Error)

        func validate() throws(Command.Error)
    }
}

extension Command.Schema.Reader {

    package mutating func read() throws(Command.Error) {
        var tokens = Command.Tokenizer.Tokens(argv)
        var place = 0
        while let token = try tokens.next() {
            switch token.kind {
            case .positional(let text), .value(let text):
                try read(positional: text, of: token, at: &place)

            case .long(let name):
                try read(long: name, of: token, from: &tokens)

            case .shortCluster(let cluster):
                if let first = cluster.first, first.isASCII, first.isNumber,
                    option(short: first) == nil, flag(short: first) == nil, positional(at: place) != nil
                {
                    try read(positional: "-" + cluster + (tokens.takeAttached() ?? ""), of: token, at: &place)
                } else {
                    try read(cluster: cluster, of: token, from: &tokens)
                }

            case .endOfOptions, .separator:
                break
            }
        }
        try fill()
        if let missing = positional(missingFrom: place) {
            throw .missingPositional(name: name(of: missing), position: endPosition())
        }
        try validate()
    }

    mutating func read(positional text: String, of token: Argument.Token, at place: inout Int) throws(Command.Error) {
        guard let binding = positional(at: place) else {
            if place > 0, let last = positional(at: place - 1) {
                throw .validationFailed(reason: "Expected at most 1 value(s) for positional '\(name(of: last))', got 2.")
            }
            throw .unexpectedPositional(value: text, position: position(of: token))
        }
        guard store(text, in: binding) else {
            throw .invalidValue(name: name(of: binding), value: text, position: position(of: token))
        }
        place += 1
    }

    mutating func read(
        long name: String,
        of token: Argument.Token,
        from tokens: inout Command.Tokenizer.Tokens
    ) throws(Command.Error) {
        if let option = option(long: name) {
            try read(option, written: "--\(name)", of: token, from: &tokens)
        } else if let flag = flag(long: name) {
            set(flag)
        } else if name == "help" {
            throw .helpRequested
        } else if name == "version", !version.isEmpty {
            throw .versionRequested(version: version)
        } else {
            throw .unknownLongOption(
                name: "--\(name)",
                position: position(of: token),
                suggestion: suggestion(forLongOption: name)
            )
        }
    }

    mutating func read(
        cluster: String,
        of token: Argument.Token,
        from tokens: inout Command.Tokenizer.Tokens
    ) throws(Command.Error) {
        if let first = cluster.first, cluster.count == 1 {
            if let option = option(short: first) {
                try read(option, written: "-\(first)", of: token, from: &tokens)
                return
            }
            if first == "h", tokens.attached == nil, flag(short: first) == nil {
                throw .helpRequested
            }
        }
        for character in cluster + (tokens.takeAttached() ?? "") {
            guard let flag = flag(short: character) else {
                throw .unknownShortOption(name: character, position: position(of: token))
            }
            set(flag)
        }
    }

    mutating func read(
        _ option: Command.Schema.Binding,
        written name: String,
        of token: Argument.Token,
        from tokens: inout Command.Tokenizer.Tokens
    ) throws(Command.Error) {
        switch try tokens.next()?.kind {
        case .value(let text), .positional(let text):
            guard store(text, in: option) else {
                throw .invalidValue(name: name, value: text, position: position(of: token))
            }

        case .long, .shortCluster, .separator, .endOfOptions, nil:
            throw .missingOptionValue(name: name, position: position(of: token))
        }
    }

    package mutating func read(
        environment variables: [Argument.Environment.Variable.Name],
        into option: Command.Schema.Binding
    ) throws(Command.Error) {
        guard let (variable, value) = Self.firstEnvironmentValue(variables) else { return }
        guard store(value, in: option) else {
            throw .invalidEnvironmentValue(name: name(of: option), environment: variable, value: value)
        }
    }

    static func firstEnvironmentValue(
        _ variables: [Argument.Environment.Variable.Name]
    ) -> (Argument.Environment.Variable.Name, String)? {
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

extension Command.Schema.Reader {

    func position(of token: Argument.Token) -> Argument.Position {
        Argument.Position(
            argvIndex: Index<String>(Ordinal(UInt(argvIndex(of: token)))),
            byteOffset: .init(fromZero: token.range.start.retag(Byte.self))
        )
    }

    func endPosition() -> Argument.Position {
        let byteCount = argv.reduce(0) { $0 + $1.utf8.count }
        return Argument.Position(
            argvIndex: Index<String>(Ordinal(UInt(argv.count))),
            byteOffset: .init(fromZero: Index<Byte>(Ordinal(UInt(byteCount))))
        )
    }

    func argvIndex(of token: Argument.Token) -> Int {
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

    func suggestion(forLongOption name: String) -> String? {
        Self.closest(to: name, among: longNames)
    }

    static func closest(to name: String, among declared: [String]) -> String? {
        let threshold = Cardinal(Swift.UInt(Swift.max(2, name.count / 3)))
        return
            declared.lazy
            .map { (name: $0, distance: name.distance(levenshtein: $0)) }
            .filter { $0.distance <= threshold }
            .min { $0.distance < $1.distance }?
            .name
    }
}
