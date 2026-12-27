extension Command.Schema.Parser.Entry {

    package struct Flag: Sendable {

        package let name: Argument.Name

        package let apply: @Sendable (inout Root) -> Void
    }
}
