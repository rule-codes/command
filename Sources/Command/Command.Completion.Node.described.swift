extension Command.Completion.Node {

    var zsh: String {
        let function = "_\(identifier)"
        var values = ""
        var attached = ""
        var flags = ""
        var words = ""
        for (number, node) in tree.enumerated() {
            var described: [String] = []
            for option in node.options {
                described += option.spellings.map { Self.described($0, option.abstract) }
                guard let value = option.value else { continue }
                let patterns = option.spellings.map { Self.quoted("\(number):\($0)") }
                attached += "            \(patterns.joined(separator: "|"))) taking=${cur%%=*}; compset -P '*=' ;;\n"
                guard let action = zsh(value) else { continue }
                values += "        \(patterns.joined(separator: "|"))) \(action) ;;\n"
            }
            if !described.isEmpty {
                flags += "            \(number)) \(function)_offer \(described.joined(separator: " ")) ;;\n"
            }
            let names = node.subcommands.flatMap { child in
                ([child.name] + child.aliases).map { Self.described($0, child.abstract) }
            }
            if !names.isEmpty {
                words += "        \(number)) \(function)_offer \(names.joined(separator: " ")) ;;\n"
            }
        }
        var operands = ""
        for entry in operandPatterns {
            guard let action = zsh(entry.value) else { continue }
            operands += "        \(entry.pattern)) \(action) ;;\n"
        }
        return """
            #compdef \(name)

            \(function)_offer() {
                local -a candidates
                candidates=("$@")
                _describe 'argument' candidates
            }

            \(function)() {
                local cur word node=0 at=0 taking='' only=''
                integer index
                for ((index = 2; index < CURRENT; index++)); do
                    word=${words[index]}
            \(walk)
                done
                cur=${words[CURRENT]}
                if [[ -z $taking && -z $only && $cur == --*=* ]]; then
                    case "$node:${cur%%=*}" in
            \(attached)        esac
                fi
                if [[ -n $taking ]]; then
                    case "$node:$taking" in
            \(values)        esac
                    return
                fi
                if [[ -z $only && $cur == -* ]]; then
                    case $node in
            \(flags)        esac
                    return
                fi
                case $node in
            \(words)    esac
                case "$node:$at" in
            \(operands)    esac
            }

            if [[ $funcstack[1] == \(function) ]]; then
                \(function) "$@"
            else
                compdef \(function) \(Self.quoted(name))
            fi

            """
    }

    private static func described(_ word: String, _ abstract: String) -> String {
        let escaped = Self.escaped(word, characters: ["\\", ":"])
        guard !abstract.isEmpty else { return quoted(escaped) }
        return quoted(escaped + ":" + line(abstract))
    }

    private func zsh(_ value: Command.Completion.Value) -> String? {
        switch value {
        case .none: nil

        case .values(let values): "compadd -- \(values.map(Self.quoted).joined(separator: " "))"

        case .files(let extensions):
            extensions.isEmpty
                ? "_files"
                : "_files -g "
                    + Self.quoted(
                        "*.(" + extensions.map { Self.escaped($0, characters: Self.globbing) }.joined(separator: "|") + ")"
                    )

        case .directories: "_files -/"

        case .lines(let command): "compadd -- ${(f)\"$(sh -c \(Self.quoted(command)) 2>/dev/null)\"}"
        }
    }

    private static var globbing: Set<Character> {
        ["\\", "*", "?", "[", "]", "(", ")", "|", "<", ">", "#", "^", "~"]
    }
}
