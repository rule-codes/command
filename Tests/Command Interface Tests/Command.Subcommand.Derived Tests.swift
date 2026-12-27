#if Interface
    import Cardinal
    import Command
    import Command_Interface
    import Testing

    @Suite
    struct `Command.Subcommand.Derived Tests` {

        @Test
        func `the list of the subcommands is laid out as the help of a command`() {
            var buffer = ""
            Command.Subcommand.Derived<Int>.render(
                [
                    .init(
                        name: "send",
                        help: .init(abstract: "Send a parcel by the fastest road that is open today."),
                        parsing: { _ in 1 },
                        rendering: { _, _ in }
                    )
                ],
                titled: "courier",
                discussion: "Ask first.",
                into: &buffer,
                layout: .init(width: Cardinal(40))
            )
            #expect(
                buffer == """
                    USAGE: courier <subcommand>

                    Ask first.

                    SUBCOMMANDS:
                      send  Send a parcel by the fastest
                            road that is open today.

                    """
            )
        }
    }
#endif
