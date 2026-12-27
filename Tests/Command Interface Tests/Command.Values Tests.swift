#if Interface
    import Argument
    import Cardinal
    import Command
    import Command_Interface
    import Environment
    import JSON
    import Testing

    @Suite
    struct `Command.Values Tests` {
        static let members = [
            JSON.Shape.Member(key: "source", shape: .string, isRequired: true),
            JSON.Shape.Member(key: "others", shape: .array(.integer), isRequired: false),
            JSON.Shape.Member(key: "maximumCount", shape: .integer, isRequired: false),
            JSON.Shape.Member(key: "tags", shape: .array(.string), isRequired: false),
            JSON.Shape.Member(key: "dryRun", shape: .boolean, isRequired: false),
        ]
        static let fields = [
            Command.Field("source", isArgument: true),
            Command.Field("others", isArgument: true),
            Command.Field("maximumCount", environment: ["COMMAND_VALUES_COUNT"]),
        ]

        static func parse(_ argv: [String]) throws(Command.Error) -> Command.Values {
            try Command.Values.parse(argv, members: members, fields: fields)
        }

        static func message(_ argv: [String]) -> String? {
            do throws(Command.Error) {
                _ = try parse(argv)
                return nil
            } catch {
                return Command.Diagnostic.message(for: error)
            }
        }

        @Test
        func `Arguments, options, lists and flags each go to their member`() throws {
            let values = try Self.parse(["a", "--maximum-count=3", "1", "--tags", "x", "-2", "--dry-run", "--tags", "y", "--", "4"])
            #expect(
                values
                    == Command.Values(
                        options: ["source": .string("a"), "maximumCount": .number(3)],
                        lists: ["others": [.number(1), .number(-2), .number(4)], "tags": [.string("x"), .string("y")]],
                        flags: ["dryRun": true]
                    )
            )
        }

        @Test
        func `An option not given reads its environment variable, and one given does not`() throws {
            let (unset, set) = try Environment.overlay(["COMMAND_VALUES_COUNT": "7"]) { () throws(Command.Error) in
                (try Self.parse(["a"]), try Self.parse(["a", "--maximum-count", "3"]))
            }
            #expect(unset[option: "maximumCount"] == .number(7))
            #expect(set[option: "maximumCount"] == .number(3))
        }

        @Test
        func `an environment variable that cannot be read names its option, and a list is named the same way`() throws {
            let error = #expect(throws: Command.Error.self) {
                try Environment.overlay(["COMMAND_VALUES_COUNT": "x"]) { () throws(Command.Error) in try Self.parse(["a"]) }
            }
            #expect(error == .invalidEnvironmentValue(name: "--maximum-count", environment: "COMMAND_VALUES_COUNT", value: "x"))
            #expect(
                Self.message(["a", "--tags"]) == "Error: Missing value for option '--tags'."
            )
        }

        @Test(arguments: [
            ([], "missing"),
            (["a", "x"], "others"),
            (["a", "--maximum-count"], "--maximum-count"),
            (["a", "--maximum-count", "x"], "--maximum-count"),
            (["a", "--maximum-coun", "3"], "--maximum-count"),
            (["a", "-x"], "-x"),
            (["a", "--unknown", "-="], "argv[2]"),
        ])
        func `A refused command line names what is wrong`(argv: [String], part: String) throws {
            let message = try #require(Self.message(argv))
            #expect(message.lowercased().contains(part), "\(message)")
        }

        @Test(arguments: ["nan", "inf", "-infinity", "x"])
        func `A number that JSON cannot hold is refused`(_ text: String) {
            #expect(throws: Command.Error.self) { try Command.Parameter.value(text, as: .number) }
        }

        @Test
        func `An argument too many is refused at its place`() {
            #expect(throws: Command.Error.unexpectedPositional(value: "b", position: .init(argvIndex: 1, byteOffset: 9))) {
                try Command.Values.parse(["--dry-run", "b"], members: Self.members)
            }
        }

        @Test
        func `Help is asked for by its long and its short name`() {
            #expect(throws: Command.Error.helpRequested) { try Self.parse(["a", "--help"]) }
            #expect(throws: Command.Error.helpRequested) { try Self.parse(["a", "-h"]) }
        }

        @Test
        func `Values of an interface have no version to print`() {
            #expect(Self.message(["a", "--version"])?.contains("--version") == true)
        }

        @Test
        func `Two lists without a name are refused`() {
            #expect(throws: Command.Error.self) {
                try Command.Values.parse([], members: Self.members, fields: Self.fields + [Command.Field("tags", isArgument: true)])
            }
        }

        @Test
        func `A field that its member cannot have is refused by name`() {
            #expect(throws: Command.Error.validationFailed(reason: "Only an option with one value reads an environment variable: 'tags'.")) {
                try Command.Values.parse([], members: Self.members, fields: [Command.Field("tags", environment: ["TAGS"])])
            }
            #expect(throws: Command.Error.validationFailed(reason: "Only an option with one value reads an environment variable: 'source'.")) {
                try Command.Values.parse([], members: Self.members, fields: [Command.Field("source", environment: ["SOURCE"], isArgument: true)])
            }
            #expect(throws: Command.Error.validationFailed(reason: "A flag has no form without a name: 'dryRun'.")) {
                try Command.Values.parse([], members: Self.members, fields: [Command.Field("dryRun", isArgument: true)])
            }
        }

        @Test
        func `the help of the values is laid out as the help of a command`() {
            var buffer = ""
            Command.Values.render(
                [JSON.Shape.Member(key: "town", shape: .any, isRequired: true)],
                fields: [Command.Field("town", "Where the parcel goes, as the name of a town.")],
                titled: "courier",
                abstract: "Send a parcel by the fastest road.",
                into: &buffer,
                layout: .init(width: Cardinal(30))
            )
            #expect(
                buffer == """
                    USAGE: courier --town <json>

                    Send a parcel by the fastest
                    road.

                    OPTIONS:
                      --town <json>
                          Where the parcel goes,
                          as the name of a town.

                    """
            )
        }
    }
#endif
