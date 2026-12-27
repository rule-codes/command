extension Command.Schema.Parser.Entry {

    package struct Option: Sendable {

        package let name: Argument.Name

        package let apply: @Sendable (String, inout Root) -> Bool

        package let environment: [Argument.Environment.Variable.Name]
    }
}
