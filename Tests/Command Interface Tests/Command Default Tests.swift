#if Interface && (os(macOS) || os(Linux) || os(Windows))
    import Command
    @testable import Command_Interface
    import Interface
    import JSON
    import JSON_Macros
    import Testing

    enum Tally {
        @Coded
        struct Options: Sendable {
            var count: Swift.Int
        }

        static func invocation(_ argv: [Swift.String]) throws(Command.Error) -> Command.Invocation {
            try Command.Invocation.parse(argv, name: "tally", options: Options.self) { (_: Options) in
                Depot.API.fake(log: Depot.Log())
            }
        }
    }

    enum Outline {
        @Coded
        struct Options: Sendable {
            var label: Swift.String
            var items: [Outline.Options]
        }
    }

    @Suite
    struct `Command Default Tests` {
        static let failing = ["parcels", "retrieve", "--id", "none"]

        static func code(_ invocation: Command.Invocation) async -> Int32? {
            do throws(Command.Error) {
                _ = try await invocation.run()
                return nil
            } catch {
                guard case .exit(let code, _) = error else { return nil }
                return code
            }
        }

        @Test
        func `an option of the whole command that holds itself is read`() async throws {
            let invocation = try Command.Invocation.parse(
                ["--label", "a", "--items", #"{"label":"b","items":[]}"#] + ["parcels", "retrieve", "--id", "p-1"],
                name: "outline",
                options: Outline.Options.self
            ) { (options: Outline.Options) in
                #expect(options.items.map(\.label) == ["b"])
                return Depot.API.fake(log: Depot.Log())
            }
            #expect(await Self.code(invocation) == nil)
        }

        @Test
        func `what stands before a subcommand is chosen writes nothing`() async throws {
            #expect(try await Command.Invocation.unchosen.run().isEmpty)
        }

        @Test
        func `no subcommands are listed as none`() {
            var rendered = ""
            Command.Subcommand.Derived<Command.Invocation>.render([], titled: "none", into: &rendered)
            #expect(rendered == "USAGE: none <subcommand>\n\nSUBCOMMANDS:\n")
        }

        @Test
        func `a failed operation exits with one when no code is chosen`() async throws {
            #expect(await Self.code(try Tally.invocation(["--count", "1"] + Self.failing)) == 1)
            let derived = Command.Invocation.subcommands(of: Depot.API.fake(log: Depot.Log()))
            let parcels = try #require(derived.first { $0.name == "parcels" })
            #expect(await Self.code(try parcels.parse(subArgv: Array(Self.failing.dropFirst()))) == 1)
        }

        @Test
        func `an option of the whole command that does not decode is refused`() {
            #expect(throws: Command.Error.self) { try Tally.invocation(["--count", "many", "ping"]) }
        }

        @Test
        func `an option of the whole command without a name is refused`() {
            #expect(throws: Command.Error.validationFailed(reason: "An option of the whole command has a name: 'count'.")) {
                try Command.Invocation.parse(
                    ["ping"],
                    name: "tally",
                    options: Tally.Options.self,
                    fields: [Command.Field("count", isArgument: true)]
                ) { (_: Tally.Options) in Depot.API.fake(log: Depot.Log()) }
            }
        }

        @Test
        func `a command without a database or chosen code exits with one`() async {
            await #expect(processExitsWith: .failure) {
                await Command.main(of: Depot.API.fake(log: Depot.Log()), name: "depot", arguments: ["parcels", "retrieve", "--id", "none"])
            }
            await #expect(processExitsWith: .failure) {
                await Command.main(name: "tally", options: Tally.Options.self, arguments: ["--count", "1", "parcels", "retrieve", "--id", "none"]) {
                    (_: Tally.Options) in Depot.API.fake(log: Depot.Log())
                }
            }
        }

        static func help(_ argv: [Swift.String], descriptions: [Command.Description]) -> Command.Error? {
            do throws(Command.Error) {
                _ = try Command.Invocation.parse(argv, of: Depot.API.fake(log: Depot.Log()), name: "depot", descriptions: descriptions)
                return nil
            } catch {
                return error
            }
        }

        @Test
        func `help of a child lists its operations with what the product says of them`() {
            let descriptions = [
                Command.Description(Depot.API.Structure.parcels.self, under: [], "Handles parcels."),
                Command.Description(Depot.Parcels.Retrieve.self, under: ["parcels"], "Retrieves one parcel."),
            ]
            guard
                case .helpRequestedForSubcommand(_, let child)? = Self.help(["parcels", "--help"], descriptions: descriptions)
            else {
                Issue.record("expected help")
                return
            }
            #expect(child.hasPrefix("USAGE: depot parcels <subcommand>\n"))
            for argv in [["--help"], ["parcels", "retrieve", "--help"]] {
                do throws(Command.Error) {
                    _ = try Command.Invocation.parse(argv, of: Depot.API.fake(log: Depot.Log()), name: "depot", descriptions: descriptions)
                    Issue.record("expected help")
                } catch {
                    guard case .helpRequestedForSubcommand(_, let rendered) = error else {
                        Issue.record("got \(error)")
                        return
                    }
                    #expect(rendered.contains(argv.count == 1 ? "Handles parcels." : "Retrieves one parcel."))
                }
            }
        }

        @Test
        func `lines write each element and an element that is no scalar as JSON`() throws {
            let value = try JSON.parse(#"["a",{"b":1},2]"#)
            #expect(Command.Output.lines.string(for: value) == "a\n{\"b\":1}\n2")
            #expect(Command.Output.lines.string(for: try JSON.parse("3")) == "3")
        }
    }
#endif
