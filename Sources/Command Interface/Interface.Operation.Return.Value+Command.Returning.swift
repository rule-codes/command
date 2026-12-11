#if Interface
    public import Command
    public import Interface
    public import JSON

    extension Interface::Interface.Operation.Return.Value: Command.Returning
    where Output: JSON.Serializable {
        public static func text(of output: Output) -> String {
            Output.serialize(output).serialize()
        }
    }
#endif
