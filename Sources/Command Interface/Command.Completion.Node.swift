#if Interface
    import Command
    import JSON

    extension Command.Completion.Node {
        init(
            name: String,
            abstract: String = "",
            members: [JSON.Shape.Member],
            fields: [Command.Field],
            subcommands: [Command.Completion.Node] = []
        ) {
            var options: [Command.Completion.Option] = []
            var operands: [Command.Completion.Operand] = []
            for member in members {
                let field = Command.Values.field(for: member, in: fields)
                var shape = member.shape
                var arity = Command.Completion.Operand.Arity.one
                var takes = true
                switch Command.Parameter(member.shape) {
                case .flag:
                    takes = false

                case .list(let element):
                    shape = element
                    arity = .many

                case .option:
                    break
                }
                let value = field.completion ?? Command.Completion.Value(choices: shape)
                if field.isArgument {
                    operands.append(.init(value: value, arity: arity))
                } else {
                    options.append(
                        .init(
                            spellings: ["--" + Command.Parameter.name(of: member.key)],
                            abstract: field.help,
                            value: takes ? value : nil
                        )
                    )
                }
            }
            self.init(
                name: name,
                abstract: abstract,
                options: options + [.help],
                operands: operands,
                subcommands: subcommands
            )
        }
    }
#endif
