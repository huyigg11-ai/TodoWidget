import Foundation

struct TodoItem: Codable, Identifiable, Equatable {
    let id: UUID
    var title: String
    var done: Bool
    var createdAt: Date

    init(id: UUID = UUID(), title: String, done: Bool = false, createdAt: Date = Date()) {
        self.id = id
        self.title = title
        self.done = done
        self.createdAt = createdAt
    }
}

extension TodoItem {
    static let previewItems: [TodoItem] = [
        TodoItem(title: "整理本周计划"),
        TodoItem(title: "给妈妈回电话", done: true),
        TodoItem(title: "买牛奶和咖啡豆"),
        TodoItem(title: "写周报")
    ]
}
