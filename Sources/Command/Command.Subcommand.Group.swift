extension Command.Subcommand {
    @frozen public struct Group<Root: Sendable>: Sendable {
        public let bindings: [any Command.Subcommand.Binding<Root>]

        @inlinable
        public init(bindings: [any Command.Subcommand.Binding<Root>]) {
            self.bindings = bindings
            self.check()
        }

        @inlinable
        public init(
            @Builder _ build: () -> [any Command.Subcommand.Binding<Root>]
        ) {
            self.bindings = build()
            self.check()
        }
    }
}

extension Command.Subcommand.Group {
    @inlinable
    package func check() {
        let defaults = bindings.filter(\.isDefault)
        guard defaults.count <= 1 else {
            let names = defaults.map(\.name).joined(separator: ", ")
            preconditionFailure(
                "Command.Subcommand.Group declares more than one default subcommand: \(names). "
                    + "At most one Case may carry .default per Group."
            )
        }
    }
}
