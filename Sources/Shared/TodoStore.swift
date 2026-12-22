import Foundation
import Combine
import CoreFoundation
import WidgetKit

let todoWidgetKind = "TodoDesktopWidget"
let todoWidgetBundleID = "local.todowidget.widget"
let todoStoreNotificationName = "local.todowidget.dataChanged"

final class TodoStore: ObservableObject {
    @Published var items: [TodoItem] = [] {
        didSet {
            guard !isReloading else { return }
            save()
        }
    }

    private var isReloading = false
    private let fileURL: URL

    private let encoder: JSONEncoder = {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601
        return encoder
    }()

    private let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }()

    init() {
        fileURL = Self.dataFileURL()
        prepareDirectory()
        migrateLegacyDataIfNeeded()
        loadFromDisk()
    }

    // MARK: - 数据位置

    static var isRunningInExtension: Bool {
        Bundle.main.bundleIdentifier == todoWidgetBundleID
            || Bundle.main.bundleURL.pathExtension == "appex"
    }

    /// 小组件扩展被系统沙盒化，数据只能放在它自己的沙盒容器里。
    /// 主 App 不沙盒运行，直接读写同一个文件；ad-hoc 签名下 App Group 不可用。
    static func dataFileURL() -> URL {
        if isRunningInExtension {
            return URL(fileURLWithPath: NSHomeDirectory(), isDirectory: true)
                .appendingPathComponent("todos.json")
        }
        return FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Containers/\(todoWidgetBundleID)/Data", isDirectory: true)
            .appendingPathComponent("todos.json")
    }

    private static var legacyFileURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/TodoWidget/todos.json")
    }

    private func prepareDirectory() {
        let dir = fileURL.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
    }

    private func migrateLegacyDataIfNeeded() {
        guard !Self.isRunningInExtension else { return }
        let fm = FileManager.default
        guard !fm.fileExists(atPath: fileURL.path),
              let legacy = try? Data(contentsOf: Self.legacyFileURL),
              (try? decoder.decode([TodoItem].self, from: legacy)) != nil else {
            return
        }
        try? legacy.write(to: fileURL, options: .atomic)
    }

    // MARK: - 读写

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? decoder.decode([TodoItem].self, from: data) else {
            setSilently([])
            return
        }
        setSilently(decoded)
    }

    private func setSilently(_ newItems: [TodoItem]) {
        isReloading = true
        items = newItems
        isReloading = false
    }

    /// 其他进程（桌面小组件）改了数据后，主 App 重新读取文件。
    func reloadFromDisk() {
        loadFromDisk()
    }

    private func save() {
        do {
            let data = try encoder.encode(items)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            NSLog("TodoWidget: 保存待办失败 - \(error.localizedDescription)")
        }
        WidgetCenter.shared.reloadTimelines(ofKind: todoWidgetKind)
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(todoStoreNotificationName as CFString),
            nil,
            nil,
            true
        )
    }

    // MARK: - 数据操作

    var activeItems: [TodoItem] {
        items.filter { !$0.done }
    }

    var doneItems: [TodoItem] {
        items.filter { $0.done }
    }

    /// 未完成在前，已完成沉底，各自保持原有顺序。
    var displayItems: [TodoItem] {
        activeItems + doneItems
    }

    var pendingCount: Int {
        items.reduce(0) { $0 + ($1.done ? 0 : 1) }
    }

    func add(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        items.insert(TodoItem(title: trimmed), at: 0)
    }

    func toggle(_ item: TodoItem) {
        toggle(id: item.id)
    }

    func toggle(id: UUID) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        items[index].done.toggle()
    }

    func delete(_ item: TodoItem) {
        items.removeAll { $0.id == item.id }
    }

    func clearCompleted() {
        items.removeAll { $0.done }
    }
}
