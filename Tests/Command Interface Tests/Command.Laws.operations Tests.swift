#if Interface
    import Command
    import Command_Interface
    import Command_Test_Support
    import Interface
    import Testing

    @Suite
    struct `Command.Laws.operations Tests` {
        typealias Doubled = Interface::Interface.Join<Depot.Parcels.Structure.Offered.Operations, Depot.Parcels.Structure.Offered.Operations>

        typealias Both = Interface::Interface.Join<Depot.API.Structure.Offered.Members, Depot.API.Structure.Offered.Members>

        @Test
        func `the operations and the members of each interface obey the laws of subcommands`() {
            #expect(Command.Laws.operations(Depot.Parcels.Structure.Offered.Operations.self))
            #expect(Command.Laws.operations(Depot.API.Structure.Offered.Operations.self))
            #expect(Command.Laws.operations(Joined.API.Structure.Offered.Operations.self))
            #expect(Command.Laws.members(Depot.API.Structure.Offered.Members.self))
            #expect(Command.Laws.members(Joined.API.Structure.Offered.Members.self))
            #expect(Command.Laws.members(Vault.API.Structure.Offered.Members.self))
        }

        @Test
        func `operations and members that stand twice under one name break the laws of subcommands`() {
            #expect(!Command.Laws.operations(Doubled.self))
            #expect(!Command.Laws.members(Both.self))
        }
    }
#endif
