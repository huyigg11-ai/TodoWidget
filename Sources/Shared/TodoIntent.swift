import AppIntents
import WidgetKit
import Foundation

struct ToggleTodoIntent: AppIntent {
    static var title: LocalizedStringResource = "切换待办完成状态"
    static var openAppWhenRun: Bool = false

    @Parameter(title: "待办 ID")
    var todoID: String

    init() {}

    init(todoID: String) {
        self.todoID = todoID
    }

    func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: todoID) else {
            return .result()
        }
        let store = TodoStore()
        store.toggle(id: id)
        WidgetCenter.shared.reloadTimelines(ofKind: todoWidgetKind)
        return .result()
    }
}
