#if Interface
    import Command
    import Command_Interface
    import Testing

    @Suite(.timeLimit(.minutes(1)))
    struct `Command.Completion Tests` {
        @Test
        func `An interface's script offers each operation, each child's and their options`() async throws {
            let script = try await `Command Interface Tests`.run(["--generate-completion-script", "bash"])

            #expect(script.contains("_depot_complete_offer 'ping' 'parcels'"))
            #expect(script.contains("_depot_complete_offer 'create' 'retrieve' 'cancel' 'labels'"))
            #expect(script.contains("'--draft' '--rush-order' '-h' '--help'"))
            #expect(script.hasSuffix("complete -F _depot_complete 'depot'"))
        }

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
