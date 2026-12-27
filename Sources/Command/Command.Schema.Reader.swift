package import Argument
internal import Cardinal
package import Version

extension Command.Schema {

    package protocol Reader {

        associatedtype Slot

        associatedtype Switch

        var argv: [String] { get }

        var version: Version.Opaque? { get }

        var longNames: [String] { get }

        func option(long name: String) -> Slot?

        func option(short character: Character) -> Slot?

        func flag(long name: String) -> Switch?

        func flag(short character: Character) -> Switch?

        func positional(at place: Int) -> Slot?

        func positional(missingFrom place: Int) -> Slot?

        func name(of slot: Slot) -> String

        mutating func store(_ text: String, in slot: Slot) -> Bool

        mutating func set(_ flag: Switch) throws(Command.Error)

        mutating func fill() throws(Command.Error)

        func validate() throws(Command.Error)
    }
}

extension Command.Schema.Reader {

    package mutating func read() throws(Command.Error) {
        var tokens = Command.Tokenizer.Tokens(argv)
        var place = 0
        while let token = try tokens.next() {
            let position = tokens.position
            switch token.kind {
            case .positional(let text), .value(let text):
                try read(positional: text, at: position, place: place)
                place += 1

            case .long(let name):
                try read(long: name, at: position, from: &tokens)

            case .shortCluster(let cluster):
                if let first = cluster.first, first.isASCII, first.isNumber,
                    option(short: first) == nil, flag(short: first) == nil, positional(at: place) != nil
                {
                    try read(positional: "-" + cluster + (tokens.takeAttached() ?? ""), at: position, place: place)
                    place += 1
                } else {
                    try read(cluster: cluster, at: position, from: &tokens)
                }

            case .endOfOptions, .separator:
                break
            }
        }
        try fill()
        if let missing = positional(missingFrom: place) {
            throw .missingPositional(name: name(of: missing), position: tokens.position)
        }
        try validate()
    }

    mutating func read(positional text: String, at position: Argument.Position, place: Int) throws(Command.Error) {
        guard let binding = positional(at: place) else {
            if place > 0, let last = positional(at: place - 1) {
                throw .validationFailed(reason: "Expected at most 1 value(s) for positional '\(name(of: last))', got 2.")
            }
            throw .unexpectedPositional(value: text, position: position)
        }
        guard store(text, in: binding) else {
            throw .invalidValue(name: name(of: binding), value: text, position: position)
        }
    }

    mutating func read(
        long name: String,
        at position: Argument.Position,
        from tokens: inout Command.Tokenizer.Tokens
    ) throws(Command.Error) {
        if let option = option(long: name) {
            try read(option, written: "--\(name)", at: position, from: &tokens)
        } else if let flag = flag(long: name) {
            try set(flag)
        } else if name == "help" {
            throw .helpRequested
        } else if name == "version", let version {
            throw .versionRequested(version: version)
        } else {
            throw .unknownLongOption(
                name: "--\(name)",
                position: position,
                suggestion: suggestion(forLongOption: name)
            )
        }
    }

    mutating func read(
        cluster: String,
        at position: Argument.Position,
        from tokens: inout Command.Tokenizer.Tokens
    ) throws(Command.Error) {
        if let first = cluster.first, cluster.count == 1 {
            if let option = option(short: first) {
                try read(option, written: "-\(first)", at: position, from: &tokens)
                return
            }
            if first == "h", tokens.attached == nil, flag(short: first) == nil {
                throw .helpRequested
            }
        }
        for character in cluster + (tokens.takeAttached() ?? "") {
            guard let flag = flag(short: character) else {
                throw .unknownShortOption(name: character, position: position)
            }
            try set(flag)
        }
    }

    mutating func read(
        _ option: Slot,
        written name: String,
        at position: Argument.Position,
        from tokens: inout Command.Tokenizer.Tokens
    ) throws(Command.Error) {
        switch try tokens.next()?.kind {
        case .value(let text), .positional(let text):
            guard store(text, in: option) else {
                throw .invalidValue(name: name, value: text, position: position)
            }

        case .long, .shortCluster, .separator, .endOfOptions, nil:
            throw .missingOptionValue(name: name, position: position)
        }
    }

    package mutating func read(
        environment variables: [Argument.Environment.Variable.Name],
        into option: Slot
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
            if let value = Command.variable(variable.underlying) { return (variable, value) }
        }
        return nil
    }
}

extension Command.Schema.Reader {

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
