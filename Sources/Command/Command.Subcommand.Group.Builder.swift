extension Command.Subcommand.Group {

    @resultBuilder
    public enum Builder {

        public static func buildBlock(
            _ parts: Command.Subcommand.Group<Root>...
        ) -> Command.Subcommand.Group<Root> {
            .init(joining: parts)
        }

        public static func buildExpression<Binding: Command.Subcommand.Binding>(
            _ binding: Binding
        ) -> Command.Subcommand.Group<Root> where Binding.Root == Root {
            .init(binding)
        }

        public static func buildExpression(
            _ group: Command.Subcommand.Group<Root>
        ) -> Command.Subcommand.Group<Root> {
            group
        }

        public static func buildEither(
            first: Command.Subcommand.Group<Root>
        ) -> Command.Subcommand.Group<Root> {
            first
        }

        public static func buildEither(
            second: Command.Subcommand.Group<Root>
        ) -> Command.Subcommand.Group<Root> {
            second
        }

        public static func buildOptional(
            _ part: Command.Subcommand.Group<Root>?
        ) -> Command.Subcommand.Group<Root> {
            part ?? .init(joining: [])
        }

        public static func buildArray(
            _ parts: [Command.Subcommand.Group<Root>]
        ) -> Command.Subcommand.Group<Root> {
            .init(joining: parts)
        }
    }
}
