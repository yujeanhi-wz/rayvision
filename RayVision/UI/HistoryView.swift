import SwiftUI

struct HistoryView: View {
    @EnvironmentObject var app: AppState
    @State private var selected: RecognitionRecord?

    var body: some View {
        NavigationStack {
            Group {
                if app.history.records.isEmpty {
                    ContentUnavailableView(
                        "还没有识别记录",
                        systemImage: "clock.arrow.circlepath",
                        description: Text("拍一张照片识别后，结果会自动保存在这里。")
                    )
                } else {
                    List {
                        ForEach(app.history.records) { record in
                            Button { selected = record } label: {
                                HStack(spacing: 12) {
                                    if let image = UIImage(data: record.imageData) {
                                        Image(uiImage: image)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(width: 56, height: 56)
                                            .clipped()
                                            .cornerRadius(8)
                                    }
                                    VStack(alignment: .leading, spacing: 4) {
                                        Text(record.answer)
                                            .lineLimit(2)
                                            .font(.subheadline)
                                        Text(record.date, style: .relative)
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                        .onDelete { app.history.remove(at: $0) }
                    }
                }
            }
            .navigationTitle("历史")
            .toolbar {
                if !app.history.records.isEmpty {
                    Button("清空") { app.history.clear() }
                }
            }
            .sheet(item: $selected) { record in
                HistoryDetailView(record: record)
            }
        }
    }
}

private struct HistoryDetailView: View {
    let record: RecognitionRecord
    @EnvironmentObject var app: AppState
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let image = UIImage(data: record.imageData) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12))
                    }
                    if !record.question.isEmpty {
                        Text("问题：\(record.question)")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Text(record.answer)
                        .textSelection(.enabled)
                    Text(record.provider)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding()
            }
            .navigationTitle("识别详情")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        app.speech.speak(record.answer)
                    } label: {
                        Image(systemName: "speaker.wave.2")
                    }
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
        }
    }
}
