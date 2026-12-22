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
            for member in members
            where member.isRequired && Command.Parameter(member.shape) == .option && self[option: member.key] == nil {
                var reason = "Missing required option '--"
                reason.reserveCapacity(reason.utf8.count + 2 * member.key.utf8.count + 2)
                Command.Parameter.write(name: member.key, into: &reason)
                reason += "'."
                throw .validationFailed(reason: reason)
            }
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

        static func write(usage member: JSON.Shape.Member, _ field: Command.Field, into buffer: inout String) {
            var shape = member.shape
            var isList = false
            if case .list(let element) = Command.Parameter(member.shape) {
                shape = element
                isList = true
            }
            if field.isArgument {
                buffer += "<"
                if let placeholder = field.placeholder {
                    buffer += placeholder
                } else {
                    Command.Parameter.write(name: member.key, into: &buffer)
                }
                buffer += isList ? "> ..." : ">"
            } else if let placeholder = field.placeholder {
                buffer += "--"
                Command.Parameter.write(name: member.key, into: &buffer)
                buffer += " <"
                buffer += placeholder
                buffer += isList ? "> ..." : ">"
            } else {
                buffer += "--"
                Command.Parameter.write(name: member.key, into: &buffer)
                if Command.Parameter(member.shape) != .flag {
                    buffer += " <"
                    Command.Parameter.write(placeholder: shape, into: &buffer)
                    buffer += isList ? "> ..." : ">"
                }
            }
        }

        static func write(usage members: [JSON.Shape.Member], _ fields: [Command.Field], into buffer: inout String) {
            write(usage: members, fields, isArgument: false, into: &buffer)
            write(usage: members, fields, isArgument: true, into: &buffer)
        }

        static func write(
            usage members: [JSON.Shape.Member],
            _ fields: [Command.Field],
            isArgument: Bool,
            into buffer: inout String
        ) {
            for member in members {
                let declared = field(for: member, in: fields)
                guard declared.isArgument == isArgument else { continue }
                buffer += member.isRequired ? " " : " ["
                write(usage: member, declared, into: &buffer)
                if !member.isRequired { buffer += "]" }
            }
        }

        static func sections(_ members: [JSON.Shape.Member], _ fields: [Command.Field], into buffer: inout String) {
            section("ARGUMENTS", members, fields, isArgument: true, into: &buffer)
            section("OPTIONS", members, fields, isArgument: false, into: &buffer)
        }

        static func section(
            _ title: String,
            _ members: [JSON.Shape.Member],
            _ fields: [Command.Field],
            isArgument: Bool,
            into buffer: inout String
        ) {
            var isTitled = false
            for member in members {
                let declared = field(for: member, in: fields)
                guard declared.isArgument == isArgument else { continue }
                if !isTitled {
                    buffer += "\n"
                    buffer += title
                    buffer += ":\n"
                    isTitled = true
                }
                buffer += "  "
                write(usage: member, declared, into: &buffer)
                if !declared.help.isEmpty {
                    buffer += "  "
                    buffer += declared.help
                }
                if !declared.environment.isEmpty {
                    var separator = " [env: "
                    for variable in declared.environment {
                        buffer += separator
                        buffer += variable.underlying
                        separator = ", "
                    }
                    buffer += "]"
                }
                buffer += "\n"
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
            buffer += "USAGE: "
            buffer += name
            write(usage: members, fields, into: &buffer)
            buffer += "\n"
            paragraph(abstract, into: &buffer)
            paragraph(discussion, into: &buffer)
            sections(members, fields, into: &buffer)
        }

        static func paragraph(_ text: String, into buffer: inout String) {
            guard !text.isEmpty else { return }
            buffer += "\n"
            buffer += text
            buffer += "\n"
        }
    }
#endif
