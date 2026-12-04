extension Command.Schema.Parser.Entry.Option {

    @usableFromInline
    internal struct Many: Sendable {

        @usableFromInline let name: Argument.Name

        @usableFromInline let arity: Argument.Arity

        @usableFromInline let append: @Sendable (String, inout Root) -> Bool

        @usableFromInline let count: @Sendable (Root) -> Int
    }
}
