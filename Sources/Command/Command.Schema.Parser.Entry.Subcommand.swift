extension Command.Schema.Parser.Entry {

    package struct Subcommand: Sendable {

        package let bindings: [any Command.Subcommand.Binding<Root>]
    }
}
