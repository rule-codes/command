#if Interface
    import Command
    import Command_Interface
    import Interface
    import JSON
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    enum `Command Interface Tests` {}

    extension `Command Interface Tests` {
        static func run(
            _ argv: [String],
            log: Depot.Log = Depot.Log(),
            descriptions: [Command.Description] = []
        ) async throws(Command.Error) -> String {
            let invocation = try Command.Invocation.parse(
                argv,
                of: Depot.API.fake(log: log),
                name: "depot",
                descriptions: descriptions
            )
            return try await invocation.run()
        }

        static func failure(_ argv: [String], descriptions: [Command.Description] = []) async -> Command.Error? {
            do throws(Command.Error) {
                _ = try await run(argv, descriptions: descriptions)
                return nil
            } catch {
                return error
            }
        }

        @Suite(.hang)
        struct Test {
            @Test
            func `An interface gives one subcommand per operation, its own first and then each child's`() {
                let names = Command.Invocation.subcommands(of: Depot.API.fake(log: Depot.Log())).map(\.name)
                #expect(names == ["ping", "parcels"])
            }

            @Test
            func `An interface that offers less gives subcommands for what it offers only`() async throws {
                #expect(Command.Invocation.subcommands(of: Vault.API.fake).map(\.name) == ["count"])
                let invocation = try Command.Invocation.parse(["count"], of: Vault.API.fake, name: "vault")
                #expect(try await invocation.run() == "2")
            }

            @Test
            func `An operation without parameters runs and writes its output with the output's coder`() async throws {
                #expect(try await `Command Interface Tests`.run(["ping"]) == "true")
            }

            @Test
            func `A child's operation is a subcommand of the child, with one option per parameter`() async throws {
                let created = try await `Command Interface Tests`.run([
                    "parcels", "create", "--draft", #"{"label":"lamp","weight":2}"#, "--rush-order",
                ])
                #expect(try JSON.parse(created) == (try JSON.parse(#"{"id":"p-1","label":"lamp","weight":2,"rush_order":true}"#)))

                let plain = try await `Command Interface Tests`.run(["parcels", "create", "--draft", #"{"label":"lamp","weight":2}"#])
                #expect(try JSON.parse(plain) == (try JSON.parse(#"{"id":"p-1","label":"lamp","weight":2}"#)))

                let retrieved = try await `Command Interface Tests`.run(["parcels", "retrieve", "--id", "7"])
                #expect(String(try JSON.parse(retrieved).id) == "7")
            }

            @Test
            func `An answer that has no JSON ends the command with the reason`() async throws {
                let one = try Command.Invocation.parse(["weigh"], of: Scale.API(weigh: { _ in 1.5 }), name: "scale")
                #expect(try await one.run() == "1.5")
                let none = try Command.Invocation.parse(["weigh"], of: Scale.API(weigh: { _ in .nan }), name: "scale")
                let reason = JSON.Error.typeMismatch(expected: "a finite number", got: "nan")
                await #expect(throws: Command.Error.exit(code: 1, message: "Error: the answer has no JSON: \(reason)")) { try await none.run() }
            }

            @Test
            func `An operation without output writes nothing and runs once`() async throws {
                let log = Depot.Log()
                let output = try await `Command Interface Tests`.run(["parcels", "cancel", "--id", "p-3"], log: log)
                #expect(output.isEmpty)
                #expect(log.cancelled.withLock { $0 } == ["p-3"])
            }

            @Test
            func `An integer parameter reads a number, and an array parameter reads its option once per element`() async throws {
                let labels = try await `Command Interface Tests`.run([
                    "parcels", "labels", "--heavier-than", "2", "--tags", "fragile", "--tags", "dry",
                ])
                #expect(labels == #"["books","lamp","fragile","dry"]"#)

                let none = try await `Command Interface Tests`.run(["parcels", "labels", "--heavier-than=5"])
                #expect(none == #"["lamp"]"#)
            }

            @Test
            func `A missing required option, a value of the wrong kind and an unknown subcommand are errors`() async {
                #expect(await `Command Interface Tests`.failure(["parcels", "retrieve"]) == .validationFailed(reason: "Missing required option '--id'."))
                guard case .invalidValue(let name, let value, _) = await `Command Interface Tests`.failure(["parcels", "labels", "--heavier-than", "two"]) else {
                    Issue.record("expected an invalid value")
                    return
                }
                #expect(name == "--heavier-than" && value == "two")
                guard case .unknownSubcommand(let unknown, _, _) = await `Command Interface Tests`.failure(["parcels", "remove"]) else {
                    Issue.record("expected an unknown subcommand")
                    return
                }
                #expect(unknown == "remove")
                #expect(await `Command Interface Tests`.failure(["parcels"]) == .missingSubcommand(available: ["create", "retrieve", "cancel", "labels"]))
            }

            @Test
            func `A failure of the operation is an exit with its text`() async {
                #expect(await `Command Interface Tests`.failure(["parcels", "retrieve", "--id", "none"]) == .exit(code: 1, message: #"Error: missing("none")"#))
            }

            @Test
            func `Help lists the options and the description the product gives`() async {
                let descriptions = [Command.Description(Depot.Parcels.Retrieve.self, "Retrieves one parcel.")]
                guard
                    case .helpRequestedForSubcommand(let name, let rendered) = await `Command Interface Tests`.failure(
                        ["parcels", "retrieve", "--help"],
                        descriptions: descriptions
                    )
                else {
                    Issue.record("expected help")
                    return
                }
                #expect(name == "retrieve")
                #expect(rendered.contains("Retrieves one parcel."))
                #expect(rendered.contains("--id <string>"))
            }

            @Test
            func `A list of objects is given whole as one JSON array, or one object per option`() throws {
                let members = [JSON.Shape.Member(key: "drafts", shape: .array(.object([])), isRequired: true)]
                let whole = try Command.Values.parse(["--drafts", #"[{"weight":1},{"weight":2}]"#], members: members).json(members)
                let apart = try Command.Values.parse(["--drafts", #"{"weight":1}"#, "--drafts", #"{"weight":2}"#], members: members).json(members)
                #expect(whole.serialize() == #"{"drafts":[{"weight":1},{"weight":2}]}"#)
                #expect(apart.serialize() == whole.serialize())
            }

            @Test
            func `A choice of values reads only those values and names them as its placeholder`() throws {
                let shape = JSON.Shape.choice(["small", "large"])
                #expect(Command.Parameter.placeholder(of: shape) == "small|large")
                #expect(try Command.Parameter.value("large", as: shape) == JSON.string("large"))
                #expect(throws: Command.Error.self) { try Command.Parameter.value("huge", as: shape) }
            }
        }
    }
#endif
