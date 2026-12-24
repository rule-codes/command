import Cardinal
import Command
import Console
import Testing

@Suite
struct `Command.Layout Tests` {

    private static func help(_ width: Swift.UInt) -> Swift.String {
        Command.Help<Courier>(layout: .init(width: Cardinal(width))).serialize(Courier.schema)
    }

    @Test
    func `help of the example command at 40 columns`() {
        #expect(
            Self.help(40) == """
                USAGE: courier
                  [--destination <destination>]
                  [--deliver-before-every-other-parcel]
                  <parcel>

                OVERVIEW: Send a parcel by the fastest
                          road that is open today.

                DISCUSSION:
                  The courier reads the map before it
                  leaves.
                    - A closed road is left out and
                    another one is taken.

                ARGUMENTS:
                  <parcel>
                      What is sent.

                OPTIONS:
                  --destination <destination>
                      Where the parcel goes, as the name
                      of a town.
                  --deliver-before-every-other-parcel
                      届け物を先に届ける。🚀 急ぎの荷物
                      だけに使う。
                  -h, --help
                      Show help information.

                """
        )
    }

    @Test
    func `help of the example command at 80 columns`() {
        #expect(
            Self.help(80) == """
                USAGE: courier [--destination <destination>]
                               [--deliver-before-every-other-parcel] <parcel>

                OVERVIEW: Send a parcel by the fastest road that is open today.

                DISCUSSION:
                  The courier reads the map before it leaves.
                    - A closed road is left out and another one is taken.

                ARGUMENTS:
                  <parcel>                  What is sent.

                OPTIONS:
                  --destination <destination>
                                            Where the parcel goes, as the name of a town.
                  --deliver-before-every-other-parcel
                                            届け物を先に届ける。🚀 急ぎの荷物だけに使う。
                  -h, --help                Show help information.

                """
        )
    }

    @Test
    func `help of the example command at 200 columns`() {
        #expect(
            Self.help(200) == """
                USAGE: courier [--destination <destination>] [--deliver-before-every-other-parcel] <parcel>

                OVERVIEW: Send a parcel by the fastest road that is open today.

                DISCUSSION:
                  The courier reads the map before it leaves.
                    - A closed road is left out and another one is taken.

                ARGUMENTS:
                  <parcel>                  What is sent.

                OPTIONS:
                  --destination <destination>
                                            Where the parcel goes, as the name of a town.
                  --deliver-before-every-other-parcel
                                            届け物を先に届ける。🚀 急ぎの荷物だけに使う。
                  -h, --help                Show help information.

                """
        )
    }

    @Test
    func `a text that needs no wrapping is the same at every wider width`() {
        #expect(Self.help(200) == Self.help(100_000))
    }

    @Test
    func `no line is wider than asked except by a single long word`() {
        for width in Swift.UInt(1)...100 {
            for line in Self.help(width).split(separator: "\n") where line.columns() > Cardinal(width) {
                let word = line.drop { $0 == " " }
                #expect(!word.contains(" "), "at \(width): \(line)")
            }
        }
    }

    @Test
    func `the variable COLUMNS is taken before the terminal`() {
        #expect(Command.Layout(columns: "50", terminal: Cardinal(120)).width == Cardinal(50))
    }

    @Test
    func `the terminal gives the width where COLUMNS is not set`() {
        #expect(Command.Layout(columns: nil, terminal: Cardinal(120)).width == Cardinal(120))
    }

    @Test
    func `without a terminal the width is fixed`() {
        #expect(Command.Layout(columns: nil, terminal: nil).width == Command.Layout.unattended)
        #expect(Command.Layout(columns: "wide", terminal: .zero).width == Command.Layout.unattended)
        #expect(Command.Layout(columns: "0", terminal: nil).width == Command.Layout.unattended)
    }

    @Test
    func `a word longer than the column is not cut`() {
        #expect(Self.help(12).contains("--deliver-before-every-other-parcel"))
    }

    @Test
    func `a left part longer than its column puts the text on the next line`() {
        #expect(
            Self.help(80).contains(
                "  --destination <destination>\n                            Where the parcel goes"
            )
        )
    }

    @Test
    func `Japanese and emoji are wrapped by the columns they take`() {
        let lines = Self.help(20).split(separator: "\n")
        #expect(lines.contains("      届け物を先に届"))
        #expect(lines.contains("      ける。🚀 急ぎ"))
    }

    @Test
    func `the author's line breaks are kept in the discussion`() {
        #expect(Self.help(80).contains("before it leaves.\n    - A closed road"))
    }

    @Test
    func `the usage is wrapped between its parts`() {
        #expect(Self.help(60).contains("USAGE: courier [--destination <destination>]\n"))
    }

    @Test
    func `a width too small for two columns puts every text under its left part`() {
        #expect(Self.help(40).contains("  <parcel>\n      What is sent.\n"))
    }
}
