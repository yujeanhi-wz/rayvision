import Foundation

@MainActor
final class HistoryStore: ObservableObject {
    @Published private(set) var records: [RecognitionRecord] = []

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        return dir.appendingPathComponent("rayvision-history.json")
    }()

    init() {
        load()
    }

    func add(_ record: RecognitionRecord) {
        records.insert(record, at: 0)
        if records.count > 100 { records = Array(records.prefix(100)) }
        persist()
    }

    func remove(at offsets: IndexSet) {
        records.remove(atOffsets: offsets)
        persist()
    }

    func clear() {
        records.removeAll()
        persist()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([RecognitionRecord].self, from: data) else { return }
        records = decoded
    }

    private func persist() {
        guard let data = try? JSONEncoder().encode(records) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }
}
