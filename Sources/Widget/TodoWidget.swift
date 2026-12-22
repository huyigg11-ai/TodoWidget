import WidgetKit
import SwiftUI

struct TodoEntry: TimelineEntry {
    let date: Date
    let items: [TodoItem]

    var pendingCount: Int {
        items.reduce(0) { $0 + ($1.done ? 0 : 1) }
    }

    var totalCount: Int {
        items.count
    }

    var displayItems: [TodoItem] {
        items.filter { !$0.done } + items.filter { $0.done }
    }

    func visibleItems(limit: Int) -> [TodoItem] {
        Array(displayItems.prefix(limit))
    }
}

struct TodoProvider: TimelineProvider {
    func placeholder(in context: Context) -> TodoEntry {
        TodoEntry(date: Date(), items: TodoItem.previewItems)
    }

    func getSnapshot(in context: Context, completion: @escaping (TodoEntry) -> Void) {
        let items = context.isPreview ? TodoItem.previewItems : TodoStore().items
        completion(TodoEntry(date: Date(), items: items))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<TodoEntry>) -> Void) {
        let now = Date()
        let entry = TodoEntry(date: now, items: TodoStore().items)
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 30, to: now)
            ?? now.addingTimeInterval(30 * 60)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }
}

struct TodoDesktopWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: todoWidgetKind, provider: TodoProvider()) { entry in
            TodoWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) {
                    TodoWidgetBackground()
                }
        }
        .configurationDisplayName("待办清单")
        .description("在桌面查看并勾选待办事项")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
        .contentMarginsDisabled()
    }
}

struct TodoWidgetBundle: WidgetBundle {
    var body: some Widget {
        TodoDesktopWidget()
    }
}
