extension Command.Subcommand {

    @frozen public enum Help {}
}

extension Command.Subcommand.Help {

    @available(*, deprecated, renamed: "Command.Help.Visitor")
    public typealias Visitor<Root: Command.`Protocol`> = Command.Help<Root>.Visitor
}
