public import Serializer

extension Command.Completion {

    // UNFROZEN: a script renderer that may gain settings.
    public struct Script<Subject: Command.`Protocol`>: Serializer::Serializing {

        public let shell: Command.Completion.Shell

        @inlinable
        public init(_ shell: Command.Completion.Shell) {
            self.shell = shell
        }
    }
}

extension Command.Completion.Script {
    public typealias Output = Command.Schema.Definition<Subject>

    public typealias Buffer = Swift.String

    public typealias Failure = Never

    public typealias Body = Never

    public borrowing func serialize(
        _ output: Command.Schema.Definition<Subject>,
        into buffer: inout Swift.String
    ) {
        var visitor = Command.Completion.Visitor<Subject>()
        output.accept(&visitor)
        let configuration = Subject.configuration
        buffer += visitor.node(configuration: configuration, name: configuration.name).script(for: shell)
    }
}

extension Command.Completion.Script: Swift.Sendable where Subject: Swift.Sendable {}
extension Command.Completion.Script: Swift.Equatable where Subject: Swift.Equatable {}
extension Command.Completion.Script: Swift.Hashable where Subject: Swift.Hashable {}
