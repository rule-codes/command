import Testing

@testable import Command

extension Completion.Snapshot {
    @Suite
    struct Zsh {
        private static let expected = #"""
            #compdef tool

            _tool_offer() {
                local -a candidates
                candidates=("$@")
                _describe 'argument' candidates
            }

            _tool() {
                local cur word node=0 at=0 taking='' only=''
                integer index
                for ((index = 2; index < CURRENT; index++)); do
                    word=${words[index]}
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
                cur=${words[CURRENT]}
                if [[ -z $taking && -z $only && $cur == --*=* ]]; then
                    case "$node:${cur%%=*}" in
                        '1:-m'|'1:--mode') taking=${cur%%=*}; compset -P '*=' ;;
                        '1:--input') taking=${cur%%=*}; compset -P '*=' ;;
                        '1:--output') taking=${cur%%=*}; compset -P '*=' ;;
                        '1:--who') taking=${cur%%=*}; compset -P '*=' ;;
                        '1:--branch') taking=${cur%%=*}; compset -P '*=' ;;
                        '1:--note') taking=${cur%%=*}; compset -P '*=' ;;
                    esac
                fi
                if [[ -n $taking ]]; then
                    case "$node:$taking" in
                    '1:-m'|'1:--mode') compadd -- 'debug' 'release' ;;
                    '1:--input') _files -g '*.(swift)' ;;
                    '1:--output') _files -/ ;;
                    '1:--who') compadd -- 'a b' 'it'\''s' '$x' '[y]' ;;
                    '1:--branch') compadd -- ${(f)"$(sh -c 'printf '\''main\ntopic\n'\''' 2>/dev/null)"} ;;
                    esac
                    return
                fi
                if [[ -z $only && $cur == -* ]]; then
                    case $node in
                        0) _tool_offer '-h:Show help information.' '--help:Show help information.' '--version:Show the version.' ;;
                        1) _tool_offer '-m:The "mode" [of $HOME]: it'\''s' '--mode:The "mode" [of $HOME]: it'\''s' '--input' '--output' '--who' '--branch' '--note' '--verbose' '--color' '--no-color' '-h:Show help information.' '--help:Show help information.' ;;
                        2) _tool_offer '-h:Show help information.' '--help:Show help information.' ;;
                        3) _tool_offer '-h:Show help information.' '--help:Show help information.' ;;
                    esac
                    return
                fi
                case $node in
                    0) _tool_offer 'build:Build "it": $now [all]'\''s' 'b:Build "it": $now [all]'\''s' 'remote:Manage remotes.' ;;
                    2) _tool_offer 'add:Add a remote.' ;;
                esac
                case "$node:$at" in
                    1:0) compadd -- 'debug' 'release' ;;
                    1:*) _files ;;
                esac
            }

            if [[ $funcstack[1] == _tool ]]; then
                _tool "$@"
            else
                compdef _tool 'tool'
            fi

            """#

        @Test
        func `the zsh script of the example command is as written here`() {
            #expect(Completion.Shell.script(.zsh) == Self.expected)
        }
    }
}
