#if Interface
    import Argument
    public import Command
    public import JSON

    extension Command {
        // UNFROZEN: one table per kind of parameter, which grows with them.
        public struct Values: Sendable, Equatable {
            public var options: [String: JSON]
            public var lists: [String: [JSON]]
            public var flags: [String: Bool]

            @inlinable
            public init(options: [String: JSON] = [:], lists: [String: [JSON]] = [:], flags: [String: Bool] = [:]) {
                self.options = options
                self.lists = lists
                self.flags = flags
            }
        }
    }

    extension Command.Values {
        public subscript(option key: String) -> JSON? {
            get { options[key] }
            set { options[key] = newValue }
        }

        public subscript(list key: String) -> [JSON] {
            get { lists[key] ?? [] }
            set { lists[key] = newValue }
        }

        public subscript(flag key: String) -> Bool {
            get { flags[key] ?? false }
            set { flags[key] = newValue }
        }
    }

    extension Command.Values {
        public static func parse(
            _ argv: [String],
            members: [JSON.Shape.Member],
            fields: [Command.Field] = []
        ) throws(Command.Error) -> Self {
            var parser = Command.Schema.Parser<Self>(
                tokens: try Command.Tokenizer().tokenize(argv),
                argv: argv,
                rootName: "",
                root: Self()
            )
            let definition = Command.Schema.Definition<Self> {
                for member in members {
                    node(member, field(for: member, in: fields))
                }
            }
            try definition.accept(&parser)
            try parser.finalize()
            return parser.root
        }

        public func json(_ members: [JSON.Shape.Member]) throws(Command.Error) -> JSON {
            var pairs: [(String, JSON)] = []
            pairs.reserveCapacity(members.count)
            for member in members {
                switch Command.Parameter(member.shape) {
                case .flag:
                    if self[flag: member.key] {
                        pairs.append((member.key, .bool(true)))
                    } else if member.isRequired {
                        pairs.append((member.key, .bool(false)))
                    }

                case .list(let element):
                    let elements = Self.elements(self[list: member.key], of: element)
                    if !elements.isEmpty || member.isRequired {
                        pairs.append((member.key, .array(elements)))
                    }

                case .option:
                    if let value = self[option: member.key] {
                        pairs.append((member.key, value))
                    } else if member.isRequired {
                        throw .validationFailed(reason: "Missing required option '--\(Command.Parameter.name(of: member.key))'.")
                    }
                }
            }
            return .object(pairs)
        }

        static func elements(_ values: [JSON], of element: JSON.Shape) -> [JSON] {
            if case .array = element { return values }
            return values.flatMap { value -> [JSON] in value.array ?? [value] }
        }

        static func field(for member: JSON.Shape.Member, in fields: [Command.Field]) -> Command.Field {
            fields.first { $0.key == member.key } ?? Command.Field(member.key)
        }

        static func boundary(_ argv: [String], members: [JSON.Shape.Member]) -> Int {
            let taking = Set(
                members.filter { Command.Parameter($0.shape) != .flag }.map { "--" + Command.Parameter.name(of: $0.key) }
            )
            var index = 0
            while index < argv.count, argv[index].hasPrefix("-"), argv[index] != "--" {
                index += taking.contains(argv[index]) ? 2 : 1
            }
            return Swift.min(index, argv.count)
        }

        static func node(_ member: JSON.Shape.Member, _ field: Command.Field) -> any Command.Schema.Node<Self> {
            let name = Command.Parameter.name(of: member.key)
            let long = Argument.Name.long(Argument.Name.Long(_unchecked: name))
            let parameter = Command.Parameter(member.shape)
            var shape = member.shape
            if case .list(let element) = parameter { shape = element }
            let placeholder = field.placeholder ?? Command.Parameter.placeholder(of: shape)
            let value: @Sendable (String) throws(Command.Error) -> JSON = { [shape] text throws(Command.Error) in
                try Command.Parameter.value(text, as: shape)
            }
            precondition(
                field.environment.isEmpty || (parameter == .option && !field.isArgument),
                "only an option with one value reads an environment variable: \(member.key)"
            )
            switch parameter {
            case .flag:
                precondition(!field.isArgument, "a flag has no form without a name: \(member.key)")
                return Command.Flag<Self>(\Self.[flag: member.key], name: long)

            case .list where field.isArgument:
                return Command.Positional<Self, JSON>.Many(
                    \Self.[list: member.key],
                    name: name,
                    placeholder: placeholder,
                    transform: value
                )

            case .list:
                return Command.Option<Self, JSON>.Many(
                    \Self.[list: member.key],
                    name: long,
                    placeholder: placeholder,
                    transform: value
                )

            case .option where field.isArgument:
                return Command.Positional<Self, JSON?>(
                    \Self.[option: member.key],
                    name: name,
                    placeholder: placeholder,
                    arity: member.isRequired ? .exactly(1) : .atMost(1)
                ) { text throws(Command.Error) in try value(text) }

            case .option:
                return Command.Option<Self, JSON?>(
                    \Self.[option: member.key],
                    name: long,
                    placeholder: placeholder,
                    environments: field.environment
                ) { text throws(Command.Error) in try value(text) }
            }
        }

        static func usage(_ member: JSON.Shape.Member, _ field: Command.Field) -> String {
            var usage = Command.Parameter.usage(of: member)
            let parameter = Command.Parameter(member.shape)
            if field.isArgument {
                usage = "<\(field.placeholder ?? Command.Parameter.name(of: member.key))>"
                if case .list = parameter { usage += " ..." }
            } else if let placeholder = field.placeholder {
                let ending = if case .list = parameter { "> ..." } else { ">" }
                usage = "--\(Command.Parameter.name(of: member.key)) <\(placeholder)\(ending)"
            }
            return usage
        }

        static func usage(_ members: [JSON.Shape.Member], _ fields: [Command.Field]) -> String {
            let declared = members.map { ($0, field(for: $0, in: fields)) }
            let ordered = declared.filter { !$0.1.isArgument } + declared.filter { $0.1.isArgument }
            return ordered.map { member, field in
                member.isRequired ? " \(usage(member, field))" : " [\(usage(member, field))]"
            }.joined()
        }

        static func sections(_ members: [JSON.Shape.Member], _ fields: [Command.Field], into buffer: inout String) {
            let declared = members.map { ($0, field(for: $0, in: fields)) }
            for (title, isArgument) in [("ARGUMENTS", true), ("OPTIONS", false)] {
                let rows = declared.filter { $0.1.isArgument == isArgument }
                guard !rows.isEmpty else { continue }
                buffer += "\n\(title):\n"
                for (member, field) in rows {
                    buffer += "  \(usage(member, field))"
                    if !field.help.isEmpty { buffer += "  \(field.help)" }
                    if !field.environment.isEmpty {
                        buffer += " [env: \(field.environment.map(\.underlying).joined(separator: ", "))]"
                    }
                    buffer += "\n"
                }
            }
        }

        public static func render(
            _ members: [JSON.Shape.Member],
            fields: [Command.Field] = [],
            titled name: String,
            abstract: String,
            discussion: String = "",
            into buffer: inout String
        ) {
            buffer += "USAGE: \(name)\(usage(members, fields))\n"
            for text in [abstract, discussion] where !text.isEmpty {
                buffer += "\n\(text)\n"
            }
            sections(members, fields, into: &buffer)
        }
    }
#endif
