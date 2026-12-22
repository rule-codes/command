#if Interface
    public import Command
    public import Interface

    extension Command {
        // UNFROZEN: a record of help text still being designed.
        public struct Description: Sendable {
            public var subcommand: ObjectIdentifier
            public var names: [String]?
            public var text: String
            public var discussion: String
            public var fields: [Command.Field]
            public var output: Command.Output

            public init<Operation: Interface::Interface.Operation.Declared>(
                _ operation: Operation.Type,
                under names: [String]? = nil,
                _ text: String,
                discussion: String = "",
                fields: [Command.Field] = [],
                output: Command.Output = .json
            ) {
                self.subcommand = ObjectIdentifier(operation)
                self.names = names
                self.text = text
                self.discussion = discussion
                self.fields = fields
                self.output = output
            }

            public init<Member: Interface::Interface.Member>(
                _ member: Member.Type,
                under names: [String]? = nil,
                _ text: String,
                discussion: String = "",
                fields: [Command.Field] = [],
                output: Command.Output = .json
            ) {
                self.subcommand = ObjectIdentifier(member)
                self.names = names
                self.text = text
                self.discussion = discussion
                self.fields = fields
                self.output = output
            }
        }
    }

    extension Command.Description {
        static func find(for subcommand: Any.Type, under names: [String], in descriptions: [Self]) -> Self? {
            descriptions.first {
                $0.subcommand == ObjectIdentifier(subcommand) && ($0.names == nil || $0.names == names)
            }
        }
    }
#endif
