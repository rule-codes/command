extension Command.Schema.Parser.Entry {

    @usableFromInline
    internal struct Subcommand: Sendable {

        @usableFromInline let bindings: [any Command.Subcommand.Binding<Root>]
    }
}
