#if Interface
    import Command
    package import JSON

    extension Command.Values.Reader {
        // UNFROZEN: a list of kinds of member that takes a text, which may grow.
        package enum Slot: Sendable {
            case one(JSON.Shape.Member, isArgument: Bool)
            case many(JSON.Shape.Member, of: JSON.Shape, isArgument: Bool)
        }
    }
#endif
