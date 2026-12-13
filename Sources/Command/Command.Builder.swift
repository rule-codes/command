extension Command {

    @resultBuilder
    public enum Builder<Root: Sendable> {

        public static func buildBlock(
            _ parts: Command.Schema.Definition<Root>...
        ) -> Command.Schema.Definition<Root> {
            .init(joining: parts)
        }

        public static func buildExpression<Node: Command.Schema.Node>(
            _ node: Node
        ) -> Command.Schema.Definition<Root> where Node.Root == Root {
            .init(node)
        }

        public static func buildEither(
            first: Command.Schema.Definition<Root>
        ) -> Command.Schema.Definition<Root> {
            first
        }

        public static func buildEither(
            second: Command.Schema.Definition<Root>
        ) -> Command.Schema.Definition<Root> {
            second
        }

        public static func buildOptional(
            _ part: Command.Schema.Definition<Root>?
        ) -> Command.Schema.Definition<Root> {
            part ?? .init(joining: [])
        }

        public static func buildArray(
            _ parts: [Command.Schema.Definition<Root>]
        ) -> Command.Schema.Definition<Root> {
            .init(joining: parts)
        }
    }
}
