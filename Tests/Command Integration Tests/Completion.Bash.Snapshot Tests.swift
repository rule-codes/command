import Testing

@testable import Command

extension Completion.Snapshot {
    @Suite
    struct Bash {
        private static let expected = #"""
            _tool_complete_offer() {
                local candidate inserted
                for candidate in "$@"; do
                    printf -v inserted '%q' "$candidate"
                    if [[ $candidate == "$cur"* || $inserted == "$cur"* ]]; then COMPREPLY+=("$inserted"); fi
                done
            }

            _tool_complete_files() {
                local file extension
                compopt -o filenames 2>/dev/null
                while IFS= read -r file; do
                    if [[ $# == 0 || -d $file ]]; then COMPREPLY+=("$file"); continue; fi
                    for extension in "$@"; do
                        if [[ $file == *."$extension" ]]; then COMPREPLY+=("$file"); break; fi
                    done
                done < <(compgen -f -- "$cur")
            }

            _tool_complete_directories() {
                local directory
                compopt -o filenames 2>/dev/null
                while IFS= read -r directory; do COMPREPLY+=("$directory"); done < <(compgen -d -- "$cur")
            }

            _tool_complete_lines() {
                local line
                while IFS= read -r line; do _tool_complete_offer "$line"; done < <(sh -c "$1" 2>/dev/null)
            }

            _tool_complete() {
                local cur word node=0 at=0 taking='' only='' index
                COMPREPLY=()
                cur=${COMP_WORDS[COMP_CWORD]}
                for ((index = 1; index < COMP_CWORD; index++)); do
                    word=${COMP_WORDS[index]}
                    if [[ $word == '=' ]]; then continue; fi
                    if [[ -n $taking ]]; then taking=''; continue; fi
                    if [[ -z $only ]]; then
                        if [[ $word == -- ]]; then only=1; continue; fi
                        if [[ $word == -?* ]]; then
                            case "$node:$word" in
                                '1:-m'|'1:--mode'|'1:--input'|'1:--output'|'1:--who'|'1:--branch'|'1:--note') taking=$word ;;
                            esac
                            continue
                        fi
                    fi
                    case "$node:$word" in
                        '0:build'|'0:b') node=1; at=0; continue ;;
                        '0:remote') node=2; at=0; continue ;;
                        '2:add') node=3; at=0; continue ;;
                    esac
                    at=$((at + 1))
                done
                if [[ $cur == '=' ]]; then cur=''; fi
                if [[ -n $taking ]]; then
                    case "$node:$taking" in
                    '1:-m'|'1:--mode') _tool_complete_offer 'debug' 'release' ;;
                    '1:--input') _tool_complete_files 'swift' ;;
                    '1:--output') _tool_complete_directories ;;
                    '1:--who') _tool_complete_offer 'a b' 'it'\''s' '$x' '[y]' ;;
                    '1:--branch') _tool_complete_lines 'printf '\''main\ntopic\n'\''' ;;
                    esac
                    return 0
                fi
                if [[ -z $only && $cur == -* ]]; then
                    case $node in
                        0) _tool_complete_offer '-h' '--help' '--version' ;;
                        1) _tool_complete_offer '-m' '--mode' '--input' '--output' '--who' '--branch' '--note' '--verbose' '--color' '--no-color' '-h' '--help' ;;
                        2) _tool_complete_offer '-h' '--help' ;;
                        3) _tool_complete_offer '-h' '--help' ;;
                    esac
                    return 0
                fi
                case $node in
                    0) _tool_complete_offer 'build' 'b' 'remote' ;;
                    2) _tool_complete_offer 'add' ;;
                esac
                case "$node:$at" in
                    1:0) _tool_complete_offer 'debug' 'release' ;;
                    1:*) _tool_complete_files  ;;
                esac
                return 0
            }

            complete -F _tool_complete 'tool'

            """#

        @Test
        func `the bash script of the example command is as written here`() {
            #expect(Completion.Shell.script(.bash) == Self.expected)
        }
    }
}
