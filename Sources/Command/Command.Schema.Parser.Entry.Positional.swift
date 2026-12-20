extension Command.Schema.Parser.Entry {

    @usableFromInline
    internal struct Positional: Sendable {

        @usableFromInline let name: String

        @usableFromInline let arity: Argument.Arity

        @usableFromInline let apply: @Sendable (String, inout Root) -> Bool
    }
}

extension Command.Schema.Parser.Entry.Positional {

    @usableFromInline
    internal var minimum: Cardinal {
        switch arity {
        case .exactly(let count), .atLeast(let count): count
        case .range(let range): range.lowerBound
        case .atMost, .count: 0
        }
    }
}
