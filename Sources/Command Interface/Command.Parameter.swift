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
            for character in key {
                if character == "_" {
                    name.append("-")
                } else if character.isUppercase {
                    name.append("-")
                    name += character.lowercased()
                } else {
                    name.append(character)
                }
            }
            return name
        }

        public static func placeholder(of shape: JSON.Shape) -> String {
            switch shape {
            case .string: "string"
            case .choice(let values): values.joined(separator: "|")
            case .boolean: "boolean"
            case .integer: "integer"
            case .number: "number"
            case .optional(let wrapped): placeholder(of: wrapped)
            case .any, .array, .dictionary, .object: "json"
            }
        }

        public static func usage(of member: JSON.Shape.Member) -> String {
            let name = "--\(name(of: member.key))"
            switch Self(member.shape) {
            case .flag: return name
            case .list(let element): return "\(name) <\(placeholder(of: element))> ..."
            case .option: return "\(name) <\(placeholder(of: member.shape))>"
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
                guard let number = Double(text) else { throw .validationFailed(reason: "not a number: \(text)") }
                return .number(number)

            case .boolean:
                guard let boolean = Bool(text) else { throw .validationFailed(reason: "not a boolean: \(text)") }
                return .bool(boolean)

            case .optional(let wrapped):
                return try value(text, as: wrapped)

            case .any, .array, .dictionary, .object:
                do throws(JSON.Error) {
                    return try JSON.parse(text)
                } catch {
                    throw .validationFailed(reason: "not JSON: \(text)")
                }
            }
        }
    }
#endif
