import Argument_Test_Support
import Command

struct Courier: Command.`Protocol`, Equatable {
    var parcel: Swift.String = ""
    var destination: Swift.String = "Utrecht"
    var priority: Swift.Bool = false

    static var configuration: Command.Configuration {
        Command.Configuration(
            name: "courier",
            abstract: "Send a parcel by the fastest road that is open today.",
            discussion: """
                The courier reads the map before it leaves.
                  - A closed road is left out and another one is taken.
                """
        )
    }

    static var schema: Command.Schema.Definition<Self> {
        Command.Schema.Definition<Self> {
            Command.Positional(\.parcel, name: "parcel", help: .init(abstract: "What is sent."))
            Command.Option(
                \.destination,
                name: .literal(long: "destination"),
                help: .init(abstract: "Where the parcel goes, as the name of a town.")
            )
            Command.Flag(
                \.priority,
                name: .literal(long: "deliver-before-every-other-parcel"),
                help: .init(abstract: "届け物を先に届ける。🚀 急ぎの荷物だけに使う。")
            )
        }
    }

    mutating func run() async throws(Command.Error) {}
}
