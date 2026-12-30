public import Serializer

extension Command {
    // UNFROZEN: a help renderer that may gain settings.
    public struct Help<Subject: Command.`Protocol`>: Serializer::Serializing {
        public let layout: Command.Layout

        @inlinable
        public init(layout: Command.Layout = .init()) {
            self.layout = layout
        }
    }
}

extension Command.Help {
    public typealias Output = Command.Schema.Definition<Subject>

    public typealias Buffer = Swift.String

    public typealias Failure = Never

    public typealias Body = Never

    @inlinable
    public borrowing func serialize(
        _ output: Command.Schema.Definition<Subject>,
        into buffer: inout Swift.String
    ) {
        var visitor = Command.Help<Subject>.Visitor(
            configuration: Subject.configuration,
            layout: layout
        )
        output.accept(&visitor)
        buffer += visitor.render()
    }

    @inlinable
    public borrowing func serialize(
        _ output: Command.Schema.Definition<Subject>,
        into buffer: inout Swift.String,
        initial: Subject
    ) {
        var visitor = Command.Help<Subject>.Visitor(
            configuration: Subject.configuration,
            initial: initial,
            layout: layout
        )
        output.accept(&visitor)
        buffer += visitor.render()
    }
}

extension Command.Help: Swift.Sendable where Subject: Swift.Sendable {}
extension Command.Help: Swift.Equatable where Subject: Swift.Equatable {}
extension Command.Help: Swift.Hashable where Subject: Swift.Hashable {}
