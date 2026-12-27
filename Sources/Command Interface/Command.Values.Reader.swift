#if Interface
    import Argument
    package import Command
    package import JSON
    package import Version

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
                    guard field.environment.isEmpty || (parameter == .option && !field.isArgument) else {
                        throw .validationFailed(reason: "Only an option with one value reads an environment variable: '\(member.key)'.")
                    }
                    guard parameter != .flag || !field.isArgument else {
                        throw .validationFailed(reason: "A flag has no form without a name: '\(member.key)'.")
                    }
                    if case .list = parameter, field.isArgument {
                        guard !hasPositionalMany else { throw .repeatedPositionalMany }
                        hasPositionalMany = true
                    }
                }
            }
        }
    }

    extension Command.Values.Reader {
        func slot(of member: JSON.Shape.Member) -> Slot? {
            let isArgument = Command.Values.field(for: member, in: fields).isArgument
            return switch Command.Parameter(member.shape) {
            case .flag: nil
            case .list(let element): .many(member, of: element, isArgument: isArgument)
            case .option: .one(member, isArgument: isArgument)
            }
        }
    }

    extension Command.Values.Reader: Command.Schema.Reader {
        package var version: Version.Opaque? { nil }

        package var longNames: [String] {
            var options: [String] = []
            var lists: [String] = []
            var flags: [String] = []
            for member in members {
                let name = Command.Parameter.name(of: member.key)
                switch slot(of: member) {
                case .one(_, isArgument: false): options.append(name)
                case .many(_, of: _, isArgument: false): lists.append(name)
                case nil: flags.append(name)
                default: break
                }
            }
            return options + lists + flags + ["help"]
        }

        package func option(long name: String) -> Slot? {
            var list: Slot?
            for member in members where Command.Parameter.name(of: member.key) == name {
                switch slot(of: member) {
                case .one(_, isArgument: false)?: return .one(member, isArgument: false)
                case .many(_, let element, isArgument: false)? where list == nil: list = .many(member, of: element, isArgument: false)
                default: continue
                }
            }
            return list
        }

        package func option(short character: Character) -> Slot? { nil }

        package func flag(long name: String) -> JSON.Shape.Member? {
            members.first { Command.Parameter($0.shape) == .flag && Command.Parameter.name(of: $0.key) == name }
        }

        package func flag(short character: Character) -> JSON.Shape.Member? { nil }

        package func positional(at place: Int) -> Slot? {
            var passed = 0
            var many: Slot?
            for member in members {
                switch slot(of: member) {
                case .one(_, isArgument: true)?:
                    if passed == place { return .one(member, isArgument: true) }
                    passed += 1

                case .many(_, let element, isArgument: true)?:
                    many = .many(member, of: element, isArgument: true)

                default:
                    continue
                }
            }
            return many
        }

        package func positional(missingFrom place: Int) -> Slot? {
            var passed = 0
            for member in members {
                guard case .one(_, isArgument: true)? = slot(of: member) else { continue }
                if passed >= place, member.isRequired { return .one(member, isArgument: true) }
                passed += 1
            }
            return nil
        }

        package func name(of slot: Slot) -> String {
            switch slot {
            case .one(let member, let isArgument), .many(let member, _, let isArgument):
                (isArgument ? "" : "--") + Command.Parameter.name(of: member.key)
            }
        }

        package mutating func store(_ text: String, in slot: Slot) -> Bool {
            do throws(Command.Error) {
                switch slot {
                case .one(let member, _):
                    values.options[member.key] = try Command.Parameter.value(text, as: member.shape)

                case .many(let member, let element, _):
                    values.lists[member.key, default: []].append(try Command.Parameter.value(text, as: element))
                }
                return true
            } catch {
                return false
            }
        }

        package mutating func set(_ flag: JSON.Shape.Member) {
            values.flags[flag.key] = true
        }

        package mutating func fill() throws(Command.Error) {
            for member in members where values.options[member.key] == nil {
                guard case .one(_, isArgument: false)? = slot(of: member) else { continue }
                try read(
                    environment: Command.Values.field(for: member, in: fields).environment,
                    into: .one(member, isArgument: false)
                )
            }
        }

        package func validate() throws(Command.Error) {}
    }
#endif
