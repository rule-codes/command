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
        public static func parse(_ argv: [String], members: [JSON.Shape.Member]) throws(Command.Error) -> Self {
            var parser = Command.Schema.Parser<Self>(
                tokens: try Command.Tokenizer().tokenize(argv),
                argv: argv,
                rootName: "",
                root: Self()
            )
            let definition = Command.Schema.Definition<Self> {
                for member in members {
                    node(member)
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

        static func node(_ member: JSON.Shape.Member) -> any Command.Schema.Node<Self> {
            let name = Argument.Name.long(Argument.Name.Long(_unchecked: Command.Parameter.name(of: member.key)))
            let placeholder = Command.Parameter.placeholder(of: member.shape)
            switch Command.Parameter(member.shape) {
            case .flag:
                return Command.Flag<Self>(\Self.[flag: member.key], name: name)

            case .list(let element):
                return Command.Option<Self, JSON>.Many(
                    \Self.[list: member.key],
                    name: name,
                    placeholder: Command.Parameter.placeholder(of: element)
                ) { text throws(Command.Error) in
                    try Command.Parameter.value(text, as: element)
                }

            case .option:
                return Command.Option<Self, JSON?>(
                    \Self.[option: member.key],
                    name: name,
                    placeholder: placeholder
                ) { text throws(Command.Error) in
                    try Command.Parameter.value(text, as: member.shape)
                }
            }
        }

        public static func render(
            _ members: [JSON.Shape.Member],
            titled name: String,
            abstract: String,
            into buffer: inout String
        ) {
            buffer += "USAGE: \(name)"
            for member in members {
                let usage = Command.Parameter.usage(of: member)
                buffer += member.isRequired ? " \(usage)" : " [\(usage)]"
            }
            buffer += "\n"
            if !abstract.isEmpty {
                buffer += "\n\(abstract)\n"
            }
            guard !members.isEmpty else { return }
            buffer += "\nOPTIONS:\n"
            for member in members {
                buffer += "  \(Command.Parameter.usage(of: member))\n"
            }
        }
    }
#endif
