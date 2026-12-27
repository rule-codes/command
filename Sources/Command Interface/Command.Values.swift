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
            options[key]
        }

        public subscript(list key: String) -> [JSON] {
            lists[key] ?? []
        }

        public subscript(flag key: String) -> Bool {
            flags[key] ?? false
        }
    }

    extension Command.Values {
        public static func parse(
            _ argv: [String],
            members: [JSON.Shape.Member],
            fields: [Command.Field] = []
        ) throws(Command.Error) -> Self {
            var reader = try Reader(argv, members: members, fields: fields)
            try reader.read()
            return reader.values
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

        static func check(
            _ fields: [Command.Field],
            of members: [JSON.Shape.Member],
            in owner: String
        ) throws(Command.Error) {
            let keys = Set(members.map(\.key))
            if let field = fields.first(where: { !keys.contains($0.key) }) {
                throw .validationFailed(reason: "A field is declared that is not in \(owner): '\(field.key)'.")
            }
        }

        static func subcommand(in argv: [String], after members: [JSON.Shape.Member]) -> ArraySlice<String> {
            let taking = Set(
                members.filter { Command.Parameter($0.shape) != .flag }.map { "--" + Command.Parameter.name(of: $0.key) }
            )
            var rest = argv[...]
            while let first = rest.first, first.hasPrefix("-"), first != "--" {
                rest = rest.dropFirst(taking.contains(first) ? 2 : 1)
            }
            return rest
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

        static func usage(_ members: [JSON.Shape.Member], _ fields: [Command.Field]) -> [String] {
            usage(members, fields, isArgument: false) + usage(members, fields, isArgument: true)
        }

        static func usage(
            _ members: [JSON.Shape.Member],
            _ fields: [Command.Field],
            isArgument: Bool
        ) -> [String] {
            members.compactMap { member -> String? in
                let declared = field(for: member, in: fields)
                guard declared.isArgument == isArgument else { return nil }
                var part = member.isRequired ? "" : "["
                write(usage: member, declared, into: &part)
                if !member.isRequired { part += "]" }
                return part
            }
        }

        static func sections(
            _ members: [JSON.Shape.Member],
            _ fields: [Command.Field],
            layout: Command.Layout,
            into buffer: inout String
        ) {
            section("ARGUMENTS", members, fields, isArgument: true, layout: layout, into: &buffer)
            section("OPTIONS", members, fields, isArgument: false, layout: layout, into: &buffer)
        }

        static func section(
            _ title: String,
            _ members: [JSON.Shape.Member],
            _ fields: [Command.Field],
            isArgument: Bool,
            layout: Command.Layout,
            into buffer: inout String
        ) {
            var rows: [(left: String, right: String)] = []
            for member in members {
                let declared = field(for: member, in: fields)
                guard declared.isArgument == isArgument else { continue }
                var left = ""
                write(usage: member, declared, into: &left)
                var right = declared.help
                if !declared.environment.isEmpty {
                    var separator = right.isEmpty ? "[env: " : " [env: "
                    for variable in declared.environment {
                        right += separator
                        right += variable.underlying
                        separator = ", "
                    }
                    right += "]"
                }
                rows.append((left, right))
            }
            guard !rows.isEmpty else { return }
            buffer += "\n"
            buffer += title
            buffer += ":\n"
            layout.table(rows, into: &buffer)
        }

        public static func render(
            _ members: [JSON.Shape.Member],
            fields: [Command.Field] = [],
            titled name: String,
            abstract: String,
            discussion: String = "",
            into buffer: inout String,
            layout: Command.Layout = .init()
        ) {
            layout.usage(name, usage(members, fields), into: &buffer)
            paragraph(abstract, layout: layout, into: &buffer)
            paragraph(discussion, layout: layout, into: &buffer)
            sections(members, fields, layout: layout, into: &buffer)
        }

        static func paragraph(_ text: String, layout: Command.Layout, into buffer: inout String) {
            guard !text.isEmpty else { return }
            buffer += "\n"
            layout.paragraph(text, into: &buffer)
        }
    }

    extension Command.Values: Swift.Hashable {}
#endif
