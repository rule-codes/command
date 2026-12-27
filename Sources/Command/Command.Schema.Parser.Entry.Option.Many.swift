extension Command.Schema.Parser.Entry.Option {

    package struct Many: Sendable {

        package let name: Argument.Name

        package let arity: Argument.Arity

        package let append: @Sendable (String, inout Root) -> Bool

        package let count: @Sendable (Root) -> Cardinal
    }
}
