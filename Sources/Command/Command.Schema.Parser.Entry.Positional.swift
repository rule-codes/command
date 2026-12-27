extension Command.Schema.Parser.Entry {

    package struct Positional: Sendable {

        package let name: String

        package let arity: Argument.Arity

        package let apply: @Sendable (String, inout Root) -> Bool
    }
}

extension Command.Schema.Parser.Entry.Positional {

    package var minimum: Cardinal {
        switch arity {
        case .exactly(let count), .atLeast(let count): count
        case .range(let range): range.lowerBound
        case .atMost, .count: 0
        }
    }
}
