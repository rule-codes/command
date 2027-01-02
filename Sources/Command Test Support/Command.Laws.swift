public import Command

extension Command {
    public enum Laws {}
}

extension Command.Laws {

    public static func visiting<Node: Command.Schema.Node>(_ node: Node) -> Bool {
        var first = Visits<Node.Root>()
        var second = Visits<Node.Root>()
        do throws(Refusal) {
            try node.accept(&first)
            try node.accept(&second)
        } catch {
            return false
        }
        return first.taken.count == 1 && first.taken == second.taken
    }

    public static func refusal<Node: Command.Schema.Node>(reachesThrough node: Node) -> Bool {
        var visits = Visits<Node.Root>(isRefusing: true)
        do throws(Refusal) {
            try node.accept(&visits)
            return false
        } catch {
            return true
        }
    }

    public static func copy<Visitor: Command.Schema.Visitor, Answer: Equatable>(
        of visitor: Visitor,
        visiting definition: Command.Schema.Definition<Visitor.Root>,
        answer: (Visitor) -> Answer
    ) -> Bool {
        let before = answer(visitor)
        var first = visitor
        var second = visitor
        do throws(Visitor.Failure) {
            try definition.accept(&first)
            guard answer(visitor) == before, answer(second) == before else { return false }
            try definition.accept(&second)
        } catch {
            return false
        }
        return answer(first) == answer(second)
    }

    public static func names<Subject: Command.`Protocol`>(of _: Subject.Type) -> Bool {
        let configuration = Subject.configuration
        var visitor = Command.Completion.Visitor<Subject>()
        Subject.schema.accept(&visitor)
        let node = visitor.node(configuration: configuration, name: configuration.name, aliases: configuration.aliases)
        return !configuration.name.isEmpty
            && isDistinct([node.name] + node.aliases)
            && isDistinct(node.options.flatMap(\.spellings))
            && isDistinct(node.subcommands.flatMap { [$0.name] + $0.aliases })
    }

    public static func validation<Subject: Command.`Protocol` & Equatable>(of arguments: [String], initial: Subject) -> Bool {
        do throws(Command.Error) {
            let parsed = try Command.parse(Subject.self, from: arguments, initial: initial)
            var validated = parsed
            try validated.validate()
            return validated == parsed
        } catch {
            return false
        }
    }

    public static func completion<Binding: Command.Subcommand.Binding>(of binding: Binding) -> Bool {
        let node = binding.completion()
        return !binding.name.isEmpty
            && isDistinct([binding.name] + binding.aliases)
            && node.name == binding.name
            && node.aliases == binding.aliases
            && (binding.help.abstract.isEmpty || node.abstract == binding.help.abstract)
    }

    public static func rendering<Binding: Command.Subcommand.Binding>(of binding: Binding) -> Bool {
        let title = "outer \(binding.name)"
        var alone = ""
        binding.render(into: &alone, titled: title)
        var after = "before\n"
        binding.render(into: &after, titled: title)
        return alone.contains(title) && after == "before\n" + alone
    }

    static func isDistinct(_ names: [String]) -> Bool {
        names.allSatisfy { !$0.isEmpty } && Set(names).count == names.count
    }
}
