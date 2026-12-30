#if Interface
    import Interface
    import JSON
    import JSON_Macros
    import Synchronization

    enum Depot {

        @Coded(keys: .snake, nulls: .omitted)
        struct Parcel: Hashable, Sendable {
            var id: String
            var label: String
            var weight: Int
            var rushOrder: Bool?
        }

        @Coded
        struct Draft: Hashable, Sendable {
            var label: String
            var weight: Int
        }

        enum Failure: Swift.Error, Hashable, Sendable {
            case missing(String)
        }

        final class Log: Sendable {
            // SAFETY: a Mutex, not an actor: it guards only short appends and reads of this record, none across an await; no atomic holds a collection.
            let cancelled = Mutex<[String]>([])
        }

        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded(keys: .snake)")
        struct Parcels: Parcels.Interface, Sendable {
            protocol Interface {
                func create(_ draft: Depot.Draft, rushOrder: Bool?) async throws(Depot.Failure) -> Depot.Parcel
                func retrieve(id: String) async throws(Depot.Failure) -> Depot.Parcel
                func cancel(id: String) async throws(Depot.Failure)
                func labels(heavierThan: Int, tags: [String]) throws(Depot.Failure) -> [String]
            }
        }

        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded")
        struct API: API.Interface, Sendable {
            protocol Interface {
                var parcels: Depot.Parcels { get }
                func ping() async -> Bool
            }
        }
    }

    extension Depot.API {
        static func fake(log: Depot.Log) -> Self {
            Self(
                ping: { _ in true },
                parcels: Depot.Parcels(
                    create: { input async throws(Depot.Failure) -> Depot.Parcel in
                        Depot.Parcel(id: "p-1", label: input.draft.label, weight: input.draft.weight, rushOrder: input.rushOrder)
                    },
                    retrieve: { input async throws(Depot.Failure) -> Depot.Parcel in
                        guard input.id != "none" else { throw .missing(input.id) }
                        return Depot.Parcel(id: input.id, label: "books", weight: 3, rushOrder: nil)
                    },
                    cancel: { input async throws(Depot.Failure) in
                        guard input.id != "none" else { throw .missing(input.id) }
                        log.cancelled.withLock { $0.append(input.id) }
                    },
                    labels: { input throws(Depot.Failure) -> [String] in
                        (input.heavierThan < 3 ? ["books", "lamp"] : ["lamp"]) + input.tags
                    }
                )
            )
        }
    }

    enum Vault {

        struct Token: Sendable {
            var text: String
        }

        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded")
        struct Doors: Doors.Interface, Sendable {
            protocol Interface {
                func open(id: String) async -> Vault.Token
            }
        }

        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded")
        struct API: API.Interface, Sendable {
            protocol Interface {
                var doors: Vault.Doors { get }
                func unlock(id: String) async -> Vault.Token
                func count() async -> Int
            }
        }
    }

    extension Vault.API.Structure {
        typealias Offered = Interface::Interface.Offer<Interface::Interface.Cons<Vault.API.Count, Interface::Interface.Empty<Vault.API>>, Interface::Interface.Empty<Vault.API>>
    }

    extension Vault.API {
        static let fake = Self(unlock: { _ in .init(text: "a") }, count: { _ in 2 }, doors: .init(open: { _ in .init(text: "b") }))
    }

    enum Scale {
        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded")
        struct API: API.Interface, Sendable {
            protocol Interface {
                func weigh() async -> Double
            }
        }
    }

    enum Joined {
        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded")
        struct Door: Door.Interface, Sendable {
            protocol Interface {
                func open() async -> Int
            }
        }

        @Interface(inputConformances: ["JSON.Coded", "Swift.Sendable"], inputAttributes: "@Coded")
        struct API: API.Interface, Sendable {
            protocol Interface {
                var left: Joined.Door { get }
                var right: Joined.Door { get }
                func count() async -> Int
                func unlock() async -> Int
            }
        }
    }

    extension Joined.API.Structure {
        typealias Empty = Interface::Interface.Empty<Joined.API>
        typealias Offered = Interface::Interface.Offer<
            Interface::Interface.Join<Interface::Interface.Cons<Joined.API.Count, Empty>, Interface::Interface.Cons<Joined.API.Unlock, Empty>>,
            Interface::Interface.Join<
                Interface::Interface.Cons<Joined.API.Structure.left, Empty>, Interface::Interface.Cons<Joined.API.Structure.right, Empty>
            >
        >
    }

    extension Joined.API {
        static let fake = Self(count: { _ in 3 }, unlock: { _ in 4 }, left: .init(open: { _ in 1 }), right: .init(open: { _ in 2 }))
    }
#endif
