extension Command.Schema.Parser.Entry.Flag {

    package struct Count: Sendable {

        package let name: Argument.Name

        package let increment: @Sendable (inout Root) -> Bool
    }
}
