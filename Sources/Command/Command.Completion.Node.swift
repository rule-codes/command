extension Command.Completion {

    // UNFROZEN: a record of one command of a command line that gains fields.
    public struct Node: Sendable, Hashable, Equatable {

        public let name: String

        public let aliases: [String]

        public let abstract: String

        public let options: [Command.Completion.Option]

        public let operands: [Command.Completion.Operand]

        public let subcommands: [Command.Completion.Node]

        public init(
            name: String,
            aliases: [String] = [],
            abstract: String = "",
            options: [Command.Completion.Option] = [],
            operands: [Command.Completion.Operand] = [],
            subcommands: [Command.Completion.Node] = []
        ) {
            self.name = name
            self.aliases = aliases
            self.abstract = abstract
            self.options = options
            self.operands = operands.filter { $0.arity == .one } + operands.filter { $0.arity == .many }
            self.subcommands = subcommands
        }
    }
}

extension Command.Completion.Node {

    var bash: String {
        let function = "_\(identifier)_complete"
        var values = ""
        var flags = ""
        var words = ""
        for (number, node) in tree.enumerated() {
            for option in node.options {
                guard let value = option.value, let action = bash(value, function) else { continue }
                let patterns = option.spellings.map { Self.quoted("\(number):\($0)") }
                values += "        \(patterns.joined(separator: "|"))) \(action) ;;\n"
            }
            let spellings = node.options.flatMap(\.spellings).map(Self.quoted)
            if !spellings.isEmpty {
                flags += "            \(number)) \(function)_offer \(spellings.joined(separator: " ")) ;;\n"
            }
            let names = node.subcommands.flatMap { [$0.name] + $0.aliases }.map(Self.quoted)
            if !names.isEmpty {
                words += "        \(number)) \(function)_offer \(names.joined(separator: " ")) ;;\n"
            }
        }
        var operands = ""
        for entry in operandPatterns {
            guard let action = bash(entry.value, function) else { continue }
            operands += "        \(entry.pattern)) \(action) ;;\n"
        }
        return """
            \(function)_offer() {
                local candidate inserted
                for candidate in "$@"; do
                    printf -v inserted '%q' "$candidate"
                    if [[ $candidate == "$cur"* || $inserted == "$cur"* ]]; then COMPREPLY+=("$inserted"); fi
                done
            }

            \(function)_files() {
                local file extension
                compopt -o filenames 2>/dev/null
                while IFS= read -r file; do
                    if [[ $# == 0 || -d $file ]]; then COMPREPLY+=("$file"); continue; fi
                    for extension in "$@"; do
                        if [[ $file == *."$extension" ]]; then COMPREPLY+=("$file"); break; fi
                    done
                done < <(compgen -f -- "$cur")
            }

            \(function)_directories() {
                local directory
                compopt -o filenames 2>/dev/null
                while IFS= read -r directory; do COMPREPLY+=("$directory"); done < <(compgen -d -- "$cur")
            }

            \(function)_lines() {
                local line
                while IFS= read -r line; do \(function)_offer "$line"; done < <(sh -c "$1" 2>/dev/null)
            }

            \(function)() {
                local cur word node=0 at=0 taking='' only='' index
                COMPREPLY=()
                cur=${COMP_WORDS[COMP_CWORD]}
                for ((index = 1; index < COMP_CWORD; index++)); do
                    word=${COMP_WORDS[index]}
                    if [[ $word == '=' ]]; then continue; fi
            \(walk)
                done
                if [[ $cur == '=' ]]; then cur=''; fi
                if [[ -n $taking ]]; then
                    case "$node:$taking" in
            \(values)        esac
                    return 0
                fi
                if [[ -z $only && $cur == -* ]]; then
                    case $node in
            \(flags)        esac
                    return 0
                fi
                case $node in
            \(words)    esac
                case "$node:$at" in
            \(operands)    esac
                return 0
            }

            complete -F \(function) \(Self.quoted(name))

            """
    }

    private func bash(_ value: Command.Completion.Value, _ function: String) -> String? {
        switch value {
        case .none: nil

        case .values(let values): "\(function)_offer \(values.map(Self.quoted).joined(separator: " "))"

        case .files(let extensions): "\(function)_files \(extensions.map(Self.quoted).joined(separator: " "))"

        case .directories: "\(function)_directories"

        case .lines(let command): "\(function)_lines \(Self.quoted(command))"
        }
    }
}

extension Command.Completion.Node {

    public func script(for shell: Command.Completion.Shell) -> String {
        switch shell {
        case .bash: bash
        case .zsh: zsh
        case .fish: fish
        }
    }

    var tree: [Command.Completion.Node] {
        var list = [self]
        var index = 0
        while index < list.count {
            list += list[index].subcommands
            index += 1
        }
        return list
    }

    var children: [(node: Int, number: Int, child: Command.Completion.Node)] {
        var next = 1
        var pairs: [(node: Int, number: Int, child: Command.Completion.Node)] = []
        for (number, node) in tree.enumerated() {
            for child in node.subcommands {
                pairs.append((number, next, child))
                next += 1
            }
        }
        return pairs
    }

    var identifier: String {
        String(name.map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "_" })
    }
}

extension Command.Completion.Node {

    var walk: String {
        var taking = ""
        for (number, node) in tree.enumerated() {
            let patterns = node.options.filter { $0.value != nil }.flatMap(\.spellings).map {
                Self.quoted("\(number):\($0)")
            }
            guard !patterns.isEmpty else { continue }
            taking += "                    \(patterns.joined(separator: "|"))) taking=$word ;;\n"
        }
        var entering = ""
        for (node, number, child) in children {
            let patterns = ([child.name] + child.aliases).map { Self.quoted("\(node):\($0)") }
            entering += "            \(patterns.joined(separator: "|"))) node=\(number); at=0; continue ;;\n"
        }
        return """
                    if [[ -n $taking ]]; then taking=''; continue; fi
                    if [[ -z $only ]]; then
                        if [[ $word == -- ]]; then only=1; continue; fi
                        if [[ $word == -?* ]]; then
                            case "$node:$word" in
            \(taking)                esac
                            continue
                        fi
                    fi
                    case "$node:$word" in
            \(entering)        esac
                    at=$((at + 1))
            """
    }

    var operandPatterns: [(pattern: String, value: Command.Completion.Value)] {
        var patterns: [(pattern: String, value: Command.Completion.Value)] = []
        for (number, node) in tree.enumerated() {
            for (place, operand) in node.operands.enumerated() {
                switch operand.arity {
                case .one:
                    patterns.append(("\(number):\(place)", operand.value))

                case .many:
                    patterns.append(("\(number):*", operand.value))
                }
            }
        }
        return patterns
    }
}
