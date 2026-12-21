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
#endif
