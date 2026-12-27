extension Command.Subcommand {
    @frozen public struct Group<Root: Sendable>: Sendable {
        public let bindings: [any Command.Subcommand.Binding<Root>]

        @inlinable
        public init(@Builder _ build: () -> Self) {
            self = build()
        }
    }
}

extension Command.Subcommand.Group {
    internal init<Binding: Command.Subcommand.Binding>(_ binding: Binding) where Binding.Root == Root {
        self.bindings = [binding]
    }

    internal init(joining parts: [Self]) {
        self.bindings = parts.flatMap(\.bindings)
    }
}
