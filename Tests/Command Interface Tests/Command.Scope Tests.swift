#if Interface
    import Command
    import Command_Interface
    import Interface
    import JSON
    import JSON_Macros
    import Synchronization
    import Standard_Library_Extensions_Test_Support
    import Testing

    @Suite(.hang)
    struct `Command.Scope Tests` {
        @Coded(nulls: .omitted)
        struct Options: Sendable {
            var database: String?
        }

        enum Asked: Sendable {
            case depot(Command.Invocation)
        }

        final class Events: Sendable {
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
            let all = Mutex<[String]>([])
        }

        static func subcommands(_ events: Events) -> [Command.Subcommand.Derived<Command.Invocation>] {
            Command.Invocation.subcommands(
                within: Command.Scope(
                    options: Options.self,
                    fields: [Command.Field("database", "The depot asked.", placeholder: "url")]
                ) { (options: Options, body: @Sendable (Depot.API) async throws(Command.Error) -> String) async throws(Command.Error) -> String in
                    guard let database = options.database else { throw .validationFailed(reason: "no database") }
                    events.all.withLock { $0.append("open \(database)") }
                    defer { events.all.withLock { $0.append("close \(database)") } }
                    return try await body(Depot.API.fake(log: Depot.Log()))
                },
                descriptions: [Command.Description(subcommand: ObjectIdentifier(Depot.Parcels.Retrieve.self), "Retrieves one parcel.")]
            )
        }

        static func parse(_ argv: [String], _ events: Events) throws -> Command.Invocation {
            try #require(subcommands(events).first { $0.name == "parcels" }).parse(subArgv: argv)
        }

        @Test
        func `every subcommand takes the shared option beside its own, and the implementation lives while it runs`() async throws {
            let events = Events()
            let invocation = try Self.parse(["retrieve", "--database", "disk", "--id", "7"], events)
            #expect(events.all.withLock { $0 }.isEmpty)
            let output = try await invocation.run()
            #expect(String(try JSON.parse(output).id) == "7")
            #expect(events.all.withLock { $0 } == ["open disk", "close disk"])
        }

        @Test
        func `the implementation is left when the operation fails, and never made when the options are refused`() async throws {
            let events = Events()
            let failing = try Self.parse(["retrieve", "--id", "none", "--database", "disk"], events)
            await #expect(throws: Command.Error.exit(code: 1, message: #"Error: missing("none")"#)) { try await failing.run() }
            #expect(events.all.withLock { $0 } == ["open disk", "close disk"])
            let refused = try Self.parse(["retrieve", "--id", "7"], events)
            await #expect(throws: Command.Error.validationFailed(reason: "no database")) { try await refused.run() }
            #expect(events.all.withLock { $0 } == ["open disk", "close disk"])
        }

        @Test
        func `an input the operation cannot read is refused before the implementation is made`() {
            let events = Events()
            #expect(throws: Command.Error.self) { try Self.parse(["create", "--database", "disk", "--draft", #"{"label":"lamp"}"#], events) }
            #expect(events.all.withLock { $0 }.isEmpty)
        }

        @Test
        func `the help of a subcommand names the shared option first`() {
            #expect(
                throws: Command.Error.helpRequestedForSubcommand(
                    name: "retrieve",
                    rendered: """
                        USAGE: parcels retrieve [--database <url>] --id <string>

                        Retrieves one parcel.

                        OPTIONS:
                          --database <url>  The depot asked.
                          --id <string>

                        """
                )
            ) { try Self.parse(["retrieve", "--help"], Events()) }
        }

        static func refusal(shared: [Command.Field] = [], own: [Command.Field] = [], member: String = "database") -> Command.Error? {
            let scope = Command.Scope<Depot.Parcels>(
                members: [JSON.Shape.Member(key: member, shape: .string, isRequired: false)],
                fields: shared
            ) { _, _ async throws(Command.Error) -> String in "" }
            let subcommands = Command.Invocation.subcommands(
                within: scope,
                descriptions: [Command.Description(Depot.Parcels.Retrieve.self, "Retrieves one parcel.", fields: own)]
            )
            do throws(Command.Error) {
                _ = try subcommands.first { $0.name == "retrieve" }?.parse(subArgv: ["--id", "7"])
                return nil
            } catch {
                return error
            }
        }

        @Test
        func `a field nothing has, and a shared option named as an input, are refused by name`() {
            #expect(Self.refusal(shared: [Command.Field("database")], own: [Command.Field("id")]) == nil)
            #expect(
                Self.refusal(own: [Command.Field("ID")])
                    == .validationFailed(reason: "A field is declared that is not in retrieve: 'ID'.")
            )
            #expect(
                Self.refusal(shared: [Command.Field("base")])
                    == .validationFailed(reason: "A field is declared that is not in the shared options: 'base'.")
            )
            #expect(
                Self.refusal(member: "id")
                    == .validationFailed(reason: "An option of every subcommand has the name of an input of retrieve: 'id'.")
            )
        }

        @Test
        func `derived subcommands stand in a command of its own type`() async throws {
            let ping = try #require(Self.subcommands(Events()).first { $0.name == "ping" }).map(Asked.depot)
            #expect(ping.name == "ping")
            switch try ping.parse(subArgv: ["--database", "disk"]) {
            case .depot(let invocation): #expect(try await invocation.run() == "true")
            }
        }
    }
#endif
