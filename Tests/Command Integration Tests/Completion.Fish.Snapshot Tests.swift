import Testing

@testable import Command

extension Completion.Snapshot {
    @Suite
    struct Fish {
        private static let expected = #"""
            function __tool_state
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
                                case '1:-m' '1:--mode' '1:--input' '1:--output' '1:--who' '1:--branch' '1:--note'
                                    set taking $word
                            end
                            continue
                        end
                    end
                    switch "$node:$word"
                        case '0:build' '0:b'
                            set node 1
                            set at 0
                            continue
                        case '0:remote'
                            set node 2
                            set at 0
                            continue
                        case '2:add'
                            set node 3
                            set at 0
                            continue
                    end
                    set at (math $at + 1)
                end
                echo $node
                echo $at
                echo $taking
            end

            function __tool_within
                set -l state (__tool_state)
                test "$state[1]" = $argv[1]
            end

            function __tool_at
                set -l state (__tool_state)
                test "$state[1]" = $argv[1]; and test -z "$state[3]"
            end

            function __tool_operand
                set -l state (__tool_state)
                test "$state[1]" = $argv[1]; and test -z "$state[3]"; and test $state[2] $argv[2] $argv[3]
            end

            function __tool_files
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

            complete -c 'tool' -f
            complete -c 'tool' -n '__tool_within 0' -s 'h' -l 'help' -d 'Show help information.'
            complete -c 'tool' -n '__tool_within 0' -l 'version' -d 'Show the version.'
            complete -c 'tool' -n '__tool_at 0' -a '\'build\'' -d 'Build "it": $now [all]\'s'
            complete -c 'tool' -n '__tool_at 0' -a '\'b\'' -d 'Build "it": $now [all]\'s'
            complete -c 'tool' -n '__tool_at 0' -a '\'remote\'' -d 'Manage remotes.'
            complete -c 'tool' -n '__tool_within 1' -s 'm' -l 'mode' -d 'The "mode" [of $HOME]: it\'s' -x -a '\'debug\' \'release\''
            complete -c 'tool' -n '__tool_within 1' -l 'input' -x -a '(__tool_files \'swift\')'
            complete -c 'tool' -n '__tool_within 1' -l 'output' -x -a '(__fish_complete_directories)'
            complete -c 'tool' -n '__tool_within 1' -l 'who' -x -a '\'a b\' \'it\\\'s\' \'$x\' \'[y]\''
            complete -c 'tool' -n '__tool_within 1' -l 'branch' -x -a '(sh -c \'printf \\\'main\\\\ntopic\\\\n\\\'\' 2>/dev/null)'
            complete -c 'tool' -n '__tool_within 1' -l 'note' -x
            complete -c 'tool' -n '__tool_within 1' -l 'verbose'
            complete -c 'tool' -n '__tool_within 1' -l 'color'
            complete -c 'tool' -n '__tool_within 1' -l 'no-color'
            complete -c 'tool' -n '__tool_within 1' -s 'h' -l 'help' -d 'Show help information.'
            complete -c 'tool' -n '__tool_operand 1 -eq 0' -x -a '\'debug\' \'release\''
            complete -c 'tool' -n '__tool_operand 1 -ge 1' -r -F
            complete -c 'tool' -n '__tool_within 2' -s 'h' -l 'help' -d 'Show help information.'
            complete -c 'tool' -n '__tool_at 2' -a '\'add\'' -d 'Add a remote.'
            complete -c 'tool' -n '__tool_within 3' -s 'h' -l 'help' -d 'Show help information.'

            """#

        @Test
        func `the fish script of the example command is as written here`() {
            #expect(Completion.Shell.script(.fish) == Self.expected)
        }
    }
}
