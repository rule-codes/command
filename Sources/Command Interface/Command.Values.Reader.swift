#if Interface
    import Argument
    package import Command
    package import JSON

    extension Command.Values {
        // UNFROZEN: the values read so far, which gains fields as the members gain kinds of parameter.
        package struct Reader: Sendable {
            package let argv: [String]
            let members: [JSON.Shape.Member]
            let fields: [Command.Field]
            var values = Command.Values()

            init(
                _ argv: [String],
                members: [JSON.Shape.Member],
                fields: [Command.Field]
            ) throws(Command.Error) {
                try Command.Tokenizer().check(argv)
                self.argv = argv
                self.members = members
                self.fields = fields
                var hasPositionalMany = false
                for member in members {
                    let field = Command.Values.field(for: member, in: fields)
                    let parameter = Command.Parameter(member.shape)
                    precondition(
                        field.environment.isEmpty || (parameter == .option && !field.isArgument),
                        "only an option with one value reads an environment variable: \(member.key)"
                    )
                    precondition(parameter != .flag || !field.isArgument, "a flag has no form without a name: \(member.key)")
                    if case .list = parameter, field.isArgument {
                        guard !hasPositionalMany else { throw .repeatedPositionalMany }
                        hasPositionalMany = true
                    }
                }
            }
        }
    }

    extension Command.Values.Reader {
        func binding(at index: Int) -> Command.Schema.Binding {
            let isArgument = Command.Values.field(for: members[index], in: fields).isArgument
            return switch Command.Parameter(members[index].shape) {
            case .flag: .flag(index)
            case .list where isArgument: .positionalMany(index)
            case .list: .optionMany(index)
            case .option where isArgument: .positional(index)
            case .option: .option(index)
            }
        }

        func isNamed(_ name: String, at index: Int) -> Bool {
            Command.Parameter.name(of: members[index].key) == name
        }
    }

    extension Command.Values.Reader: Command.Schema.Reader {
        // swift-linter:disable:next raw concept
        // REASON: the text --version prints; the values of one subcommand have none.
        package var version: String { "" }

        package var longNames: [String] {
            var options: [String] = []
            var lists: [String] = []
            var flags: [String] = []
            for index in members.indices {
                let name = Command.Parameter.name(of: members[index].key)
                switch binding(at: index) {
                case .option: options.append(name)
                case .optionMany: lists.append(name)
                case .flag: flags.append(name)
                default: break
                }
            }
            return options + lists + flags + ["help"]
        }

        package func option(long name: String) -> Command.Schema.Binding? {
            var list: Command.Schema.Binding?
            for index in members.indices where isNamed(name, at: index) {
                let binding = binding(at: index)
                if case .option = binding { return binding }
                if case .optionMany = binding, list == nil { list = binding }
            }
            return list
        }

        package func option(short character: Character) -> Command.Schema.Binding? { nil }

        package func flag(long name: String) -> Command.Schema.Binding? {
            for index in members.indices where isNamed(name, at: index) {
                if case .flag = binding(at: index) { return .flag(index) }
            }
            return nil
        }

        package func flag(short character: Character) -> Command.Schema.Binding? { nil }

        package func positional(at place: Int) -> Command.Schema.Binding? {
            var left = place
            var many: Command.Schema.Binding?
            for index in members.indices {
                let binding = binding(at: index)
                if case .positional = binding {
                    if left == 0 { return binding }
                    left -= 1
                } else if case .positionalMany = binding {
                    many = binding
                }
            }
            return many
        }

        package func positional(missingFrom place: Int) -> Command.Schema.Binding? {
            var left = place
            for index in members.indices {
                guard case .positional = binding(at: index) else { continue }
                if left > 0 {
                    left -= 1
                } else if members[index].isRequired {
                    return .positional(index)
                }
            }
            return nil
        }

        package func name(of binding: Command.Schema.Binding) -> String {
            switch binding {
            case .positional(let index), .positionalMany(let index):
                Command.Parameter.name(of: members[index].key)

            case .option(let index), .optionMany(let index), .flag(let index), .flagCount(let index), .flagInverted(let index, _):
                "--" + Command.Parameter.name(of: members[index].key)

            case .flagEnumerable(_, let name):
                "--" + name
            }
        }

        package mutating func store(_ text: String, in binding: Command.Schema.Binding) -> Bool {
            do throws(Command.Error) {
                switch binding {
                case .positional(let index), .option(let index):
                    let member = members[index]
                    values.options[member.key] = try Command.Parameter.value(text, as: member.shape)
                    return true

                case .positionalMany(let index), .optionMany(let index):
                    let member = members[index]
                    guard case .list(let element) = Command.Parameter(member.shape) else { return false }
                    values.lists[member.key, default: []].append(try Command.Parameter.value(text, as: element))
                    return true

                case .flag, .flagCount, .flagInverted, .flagEnumerable:
                    return false
                }
            } catch {
                return false
            }
        }

        package mutating func set(_ binding: Command.Schema.Binding) {
            guard case .flag(let index) = binding else { return }
            values.flags[members[index].key] = true
        }

        package mutating func fill() throws(Command.Error) {
            for index in members.indices {
                guard case .option = binding(at: index), values.options[members[index].key] == nil else { continue }
                try read(environment: Command.Values.field(for: members[index], in: fields).environment, into: .option(index))
            }
        }

        package func validate() throws(Command.Error) {}
    }
#endif
