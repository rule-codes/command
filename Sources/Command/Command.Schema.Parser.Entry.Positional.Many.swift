extension Command.Schema.Parser.Entry.Positional {

    @usableFromInline
    internal struct Many: Sendable {

        @usableFromInline let name: String

        @usableFromInline let arity: Argument.Arity

        @usableFromInline let append: @Sendable (String, inout Root) -> Bool

        @usableFromInline let count: @Sendable (Root) -> Int
    }
}
