#if Interface
    public import Command
    public import Interface

    extension Interface::Interface.Operation.Return.Nothing: Command.Returning {
        public static func text(of output: Void) -> String {
            ""
        }
    }
#endif
