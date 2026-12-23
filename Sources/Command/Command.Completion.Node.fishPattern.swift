extension Command.Completion.Node {

    var fish: String {
        let function = "__\(identifier)"
        let command = Self.fishQuoted(name)
        var taking = ""
        var entering = ""
        let list = tree
        for (number, node) in list.enumerated() {
            let patterns = node.options.filter { $0.value != nil }.flatMap(\.spellings).map {
                Self.fishPattern("\(number):\($0)")
            }
            guard !patterns.isEmpty else { continue }
            taking += "                    case \(patterns.joined(separator: " "))\n                        set taking $word\n"
        }
        for pair in children {
            let child = list[pair.child]
            let patterns = ([child.name] + child.aliases).map { Self.fishPattern("\(pair.node):\($0)") }
            entering += "            case \(patterns.joined(separator: " "))\n"
            entering += "                set node \(pair.child)\n                set at 0\n                continue\n"
        }
        var completions = "complete -c \(command) -f\n"
        for (number, node) in list.enumerated() {
            let condition = Self.fishQuoted("\(function)_at \(number)")
            let within = Self.fishQuoted("\(function)_within \(number)")
            for option in node.options {
                var entry = "complete -c \(command) -n \(within)"
                for spelling in option.spellings {
                    if spelling.hasPrefix("--") {
                        entry += " -l " + Self.fishQuoted(String(spelling.dropFirst(2)))
                    } else {
                        entry += " -s " + Self.fishQuoted(String(spelling.dropFirst()))
                    }
                }
                if !option.abstract.isEmpty { entry += " -d " + Self.fishQuoted(Self.line(option.abstract)) }
                if let value = option.value { entry += fish(value, function) }
                completions += entry + "\n"
            }
            for child in node.subcommands {
                for word in [child.name] + child.aliases {
                    var entry = "complete -c \(command) -n \(condition) -a \(Self.fishQuoted(Self.fishQuoted(word)))"
                    if !child.abstract.isEmpty { entry += " -d " + Self.fishQuoted(Self.line(child.abstract)) }
                    completions += entry + "\n"
                }
            }
            for (place, operand) in node.operands.enumerated() where operand.value != .none {
                let comparison = operand.arity == .many ? "-ge" : "-eq"
                let reached = Self.fishQuoted("\(function)_operand \(number) \(comparison) \(place)")
                completions += "complete -c \(command) -n \(reached)\(fish(operand.value, function))\n"
            }
        }
        return """
            function \(function)_state
                set -l words (commandline -opc)
                set -e words[1]
                set -l node 0
                set -l at 0
                set -l taking ''
                set -l only 0
                for word in $words
                    if test -n "$taking"
                        set taking ''
                        continue
                    end
                    if test $only = 0
                        if test "$word" = --
                            set only 1
                            continue
                        end
                        if string match -q -- '-*' $word; and test "$word" != -
                            switch "$node:$word"
            \(taking)                end
                            continue
                        end
                    end
                    switch "$node:$word"
            \(entering)        end
                    set at (math $at + 1)
                end
                echo $node
                echo $at
                echo $taking
            end

            function \(function)_within
                set -l state (\(function)_state)
                test "$state[1]" = $argv[1]
            end

            function \(function)_at
                set -l state (\(function)_state)
                test "$state[1]" = $argv[1]; and test -z "$state[3]"
            end

            function \(function)_operand
                set -l state (\(function)_state)
                test "$state[1]" = $argv[1]; and test -z "$state[3]"; and test $state[2] $argv[2] $argv[3]
            end

            function \(function)_files
                set -l token (commandline -ct | string replace -r -- '^--[^=]*=' '')
                for file in $token*
                    if test -d $file
                        echo $file/
                        continue
                    end
                    for extension in $argv
                        if string match -q -- "*.$extension" $file
                            echo $file
                            break
                        end
                    end
                end
            end

            \(completions)
            """
    }

    private static func fishPattern(_ text: String) -> String {
        fishQuoted(escaped(text, characters: ["\\", "*", "?"]))
    }

    private func fish(_ value: Command.Completion.Value, _ function: String) -> String {
        switch value {
        case .none: return " -x"

        case .values(let values):
            return " -x -a " + Self.fishQuoted(values.map(Self.fishQuoted).joined(separator: " "))

        case .files(let extensions):
            guard !extensions.isEmpty else { return " -r -F" }
            let listing = "(\(function)_files \(extensions.map(Self.fishQuoted).joined(separator: " ")))"
            return " -x -a " + Self.fishQuoted(listing)

        case .directories: return " -x -a '(__fish_complete_directories)'"

        case .lines(let command):
            return " -x -a " + Self.fishQuoted("(sh -c \(Self.fishQuoted(command)) 2>/dev/null)")
        }
    }
}
