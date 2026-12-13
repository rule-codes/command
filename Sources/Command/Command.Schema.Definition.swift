extension Command.Schema {
    @frozen public struct Definition<Root: Sendable>: Sendable {
        public let nodes: [any Command.Schema.Node<Root>]

        @inlinable
        public init(@Command.Builder<Root> _ build: () -> Self) {
            self = build()
        }
    }
}

extension Command.Schema.Definition {
    internal init<Node: Command.Schema.Node>(_ node: Node) where Node.Root == Root {
        self.nodes = [node]
    }

    internal init(joining parts: [Self]) {
        self.nodes = parts.flatMap(\.nodes)
    }
}

extension Command.Schema.Definition {
    @inlinable
    public func accept<Visitor: Command.Schema.Visitor>(
        _ visitor: inout Visitor
    ) throws(Visitor.Failure) where Visitor.Root == Root {
        for node in nodes {
            try node.accept(&visitor)
        }
    }
}
