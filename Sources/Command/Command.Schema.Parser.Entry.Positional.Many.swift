extension Command.Schema.Parser.Entry.Positional {

    package struct Many: Sendable {

        package let name: String

        package let arity: Argument.Arity

        package let append: @Sendable (String, inout Root) -> Bool

        package let count: @Sendable (Root) -> Cardinal
    }
}
