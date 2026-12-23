extension Command.Completion {

    @frozen public enum Shell: String, Sendable, Hashable, CaseIterable {

        case bash

        case zsh

        case fish
    }
}
