#if Interface
    public import Command
    public import JSON

    extension Command {
        // UNFROZEN: a list of kinds of parameter that grows.
        public enum Parameter: Sendable, Equatable {
            case flag
            case list(JSON.Shape)
            case option
        }
    }

    extension Command.Parameter {
        public init(_ shape: JSON.Shape) {
            switch shape {
            case .boolean, .optional(.boolean):
                self = .flag

            case .array(let element), .optional(.array(let element)):
                self = .list(element)

            default:
                self = .option
            }
        }

        public static func name(of key: String) -> String {
            var name = ""
            write(name: key, into: &name)
            return name
        }

        static func write(name key: String, into buffer: inout String) {
            for character in key {
                if character == "_" {
                    buffer.append("-")
                } else if character.isUppercase {
                    buffer.append("-")
                    buffer += character.lowercased()
                } else {
                    buffer.append(character)
                }
            }
        }

        public static func placeholder(of shape: JSON.Shape) -> String {
            var placeholder = ""
            write(placeholder: shape, into: &placeholder)
            return placeholder
        }

        static func write(placeholder shape: JSON.Shape, into buffer: inout String) {
            switch shape {
            case .string: buffer += "string"
            case .boolean: buffer += "boolean"
            case .integer: buffer += "integer"
            case .number: buffer += "number"
            case .optional(let wrapped): write(placeholder: wrapped, into: &buffer)
            case .any, .array, .dictionary, .object, .union, .named, .reference: buffer += "json"

            case .choice(let values):
                var separator = ""
                for value in values {
                    buffer += separator
                    buffer += value
                    separator = "|"
                }
            }
        }

        public static func value(_ text: String, as shape: JSON.Shape) throws(Command.Error) -> JSON {
            switch shape {
            case .string:
                return .string(text)

            case .choice(let values):
                guard values.contains(text) else { throw .validationFailed(reason: "not one of \(values.joined(separator: ", ")): \(text)") }
                return .string(text)

            case .integer:
                guard let integer = Int(text) else { throw .validationFailed(reason: "not an integer: \(text)") }
                return .number(integer)

            case .number:
                guard let number = Double(text).flatMap(JSON.number) else { throw .validationFailed(reason: "not a number: \(text)") }
                return number

            case .boolean:
                guard let boolean = Bool(text) else { throw .validationFailed(reason: "not a boolean: \(text)") }
                return .bool(boolean)

            case .optional(let wrapped):
                return try value(text, as: wrapped)

            case .union(let shapes) where shapes.contains { $0.names(text) }:
                return .string(text)

            case .any, .array, .dictionary, .object, .union, .named, .reference:
                do throws(JSON.Error) {
                    return try JSON.parse(text)
                } catch {
                    throw .validationFailed(reason: "not JSON: \(text)")
                }
            }
        }
    }

    extension JSON.Shape {
        fileprivate func names(_ text: String) -> Bool {
            guard case .choice(let values) = self else { return false }
            return values.contains(text)
        }
    }

    extension Command.Parameter: Swift.Hashable {}
#endif
