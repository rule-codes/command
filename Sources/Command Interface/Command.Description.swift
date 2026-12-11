#if Interface
    public import Command
    public import Interface

    extension Command {
        // UNFROZEN: a record of help text still being designed.
        public struct Description: Sendable {
            public var subcommand: ObjectIdentifier
            public var names: [String]?
            public var text: String

            public init<Operation: Interface::Interface.Operation.Declared>(
                _ operation: Operation.Type,
                under names: [String]? = nil,
                _ text: String
            ) {
                self.subcommand = ObjectIdentifier(operation)
                self.names = names
                self.text = text
            }

            public init<Member: Interface::Interface.Member>(
                _ member: Member.Type,
                under names: [String]? = nil,
                _ text: String
            ) {
                self.subcommand = ObjectIdentifier(member)
                self.names = names
                self.text = text
            }
        }
    }

    extension Command.Description {
        static func text(
            for subcommand: Any.Type,
            under names: [String],
            in descriptions: [Self]
        ) -> String {
            descriptions.first {
                $0.subcommand == ObjectIdentifier(subcommand) && ($0.names == nil || $0.names == names)
            }?.text ?? ""
        }
    }
#endif
