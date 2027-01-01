#if Interface
    import Command
    import Command_Interface
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Command.Completion Tests` {
        @Test
        func `An interface's script offers each operation, each child's and their options`() async throws {
            let script = try await `Command Interface Tests`.run(["--generate-completion-script", "bash"])

            #expect(script.contains("_depot_complete_offer 'ping' 'parcels'"))
            #expect(script.contains("_depot_complete_offer 'create' 'retrieve' 'cancel' 'labels'"))
            #expect(script.contains("'--draft' '--rush-order' '-h' '--help'"))
            #expect(script.hasSuffix("complete -F _depot_complete 'depot'"))
        }

        #if os(macOS) || os(Linux) || os(Windows)
            @Test
            func `A hand-written subcommand beside the derived ones is offered, a hidden one not`() async throws {
                let invocation = try Command.Invocation.parse(
                    ["--generate-completion-script", "bash"],
                    of: Depot.API.fake(log: Depot.Log()),
                    name: "depot",
                    beside: .init {
                        Command.Subcommand.Case(
                            "version",
                            initial: { Shelf.Version() },
                            map: { _ in Command.Invocation { () async throws(Command.Error) -> String in "" } }
                        )
                        Command.Subcommand.Case(
                            "secret",
                            visibility: .hidden,
                            initial: { Shelf.Version() },
                            map: { _ in Command.Invocation { () async throws(Command.Error) -> String in "" } }
                        )
                    }
                )
                let script = try await invocation.run()

                #expect(script.contains("_depot_complete_offer 'ping' 'parcels' 'version'"))
                #expect(!script.contains("'secret'"))
            }
        #endif

        @Test
        func `A field states what its option takes`() async throws {
            let script = try await `Command Interface Tests`.run(
                ["--generate-completion-script=bash"],
                descriptions: [
                    .init(
                        Depot.Parcels.Create.self,
                        "Creates a parcel.",
                        fields: [.init("draft", completion: .files(extensions: ["json"]))]
                    )
                ]
            )

            #expect(script.contains("_depot_complete_files 'json'"))
        }
    }
#endif
