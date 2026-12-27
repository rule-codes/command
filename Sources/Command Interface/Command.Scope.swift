#if Interface
    public import Command
    public import Interface
    public import JSON

    extension Command {
        // UNFROZEN: what every subcommand of an interface shares, which grows with what they can share.
        public struct Scope<Root: Interface::Interface.Structured & Sendable>: Sendable {
            public let members: [JSON.Shape.Member]
            public let fields: [Command.Field]
            public let entering: @Sendable (JSON, @escaping @Sendable (Root) async throws(Command.Error) -> String) async throws(Command.Error) -> String

            public init(
                members: [JSON.Shape.Member] = [],
                fields: [Command.Field] = [],
                entering: @escaping @Sendable (JSON, @escaping @Sendable (Root) async throws(Command.Error) -> String) async throws(Command.Error) -> String
            ) {
                self.members = members
                self.fields = fields
                self.entering = entering
            }
        }
    }

    extension Command.Scope {
        public init<Options: JSON.Coded>(
            options: Options.Type,
            fields: [Command.Field] = [],
            entering: @escaping @Sendable (Options, @escaping @Sendable (Root) async throws(Command.Error) -> String) async throws(Command.Error) -> String
        ) {
            let members = Command.Values.members(of: Options.coder.shape)
            precondition(
                Set(fields.map(\.key)).isSubset(of: members.map(\.key)),
                "a field of the options is declared that they do not have"
            )
            self.init(members: members, fields: fields) { arguments, body async throws(Command.Error) -> String in
                try await entering(try Command.Values.options(arguments), body)
            }
        }

        init(of root: @escaping @Sendable () throws(Command.Error) -> Root) {
            self.init { _, body async throws(Command.Error) -> String in
                try await body(try root())
            }
        }
    }

    extension Command.Values {
        static func members(of shape: JSON.Shape) -> [JSON.Shape.Member] {
            if case .object(let members) = shape.unnamed { members } else { [] }
        }

        static func options<Options: JSON.Coded>(_ arguments: JSON) throws(Command.Error) -> Options {
            do throws(JSON.Error) {
                return try Options.deserialize(arguments)
            } catch {
                throw .validationFailed(reason: "\(error)")
            }
        }
    }
#endif
