import SwiftUI
import WidgetKit
import AppIntents

private let widgetAccent = Color(red: 0.47, green: 0.84, blue: 0.72)

struct TodoWidgetBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.17, blue: 0.16),
                    Color(red: 0.05, green: 0.085, blue: 0.10)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(widgetAccent.opacity(0.16))
                .frame(width: 190, height: 190)
                .blur(radius: 55)
                .offset(x: 95, y: -85)
            Circle()
                .fill(Color(red: 0.15, green: 0.35, blue: 0.55).opacity(0.18))
                .frame(width: 160, height: 160)
                .blur(radius: 50)
                .offset(x: -95, y: 100)
        }
    }
}

struct TodoWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: TodoEntry

    var body: some View {
        Group {
            switch family {
            case .systemSmall:
                SmallTodoWidget(entry: entry)
            case .systemLarge:
                LargeTodoWidget(entry: entry)
            default:
                MediumTodoWidget(entry: entry)
            }
        }
        .widgetURL(URL(string: "todowidget://open"))
    }
}

// MARK: - Small

private struct SmallTodoWidget: View {
    let entry: TodoEntry

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Text("待办")
                    .font(.system(size: 14, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.95))
                if entry.pendingCount > 0 {
                    CountBadge(count: entry.pendingCount)
                }
                Spacer(minLength: 0)
                AddTodoLink(size: 22)
            }
            if entry.displayItems.isEmpty {
                SmallEmptyState()
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(entry.visibleItems(limit: 4)) { item in
                        WidgetTodoRow(item: item, fontSize: 12, checkboxSize: 15)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct SmallEmptyState: View {
    var body: some View {
        VStack(spacing: 6) {
            Spacer(minLength: 0)
            Image(systemName: "checkmark.circle")
                .font(.system(size: 24, weight: .light))
                .foregroundStyle(Color.white.opacity(0.24))
            Text("暂无待办")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.65))
            Text("点右上角 ＋ 添加")
                .font(.system(size: 10))
                .foregroundStyle(Color.white.opacity(0.35))
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Medium

private struct MediumTodoWidget: View {
    let entry: TodoEntry

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            VStack(alignment: .leading, spacing: 0) {
                Text("待办")
                    .font(.system(size: 13.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.95))
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(entry.pendingCount)")
                        .font(.system(size: 32, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.96))
                    Text("项待完成")
                        .font(.system(size: 10, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.42))
                }
                .padding(.top, 2)
                Spacer(minLength: 0)
                AddTodoButton()
            }
            .frame(width: 104, alignment: .leading)

            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(width: 1)
                .frame(maxHeight: .infinity)

            if entry.displayItems.isEmpty {
                VStack(alignment: .leading, spacing: 5) {
                    Spacer(minLength: 0)
                    Image(systemName: "checkmark.circle")
                        .font(.system(size: 20, weight: .light))
                        .foregroundStyle(Color.white.opacity(0.22))
                    Text("暂无待办")
                        .font(.system(size: 12, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.6))
                    Text("点左侧「添加」开始记录")
                        .font(.system(size: 10))
                        .foregroundStyle(Color.white.opacity(0.32))
                    Spacer(minLength: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            } else {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(entry.visibleItems(limit: 4)) { item in
                        WidgetTodoRow(item: item, fontSize: 12.5, checkboxSize: 15)
                    }
                    Spacer(minLength: 0)
                    if entry.totalCount > 4 {
                        Text("还有 \(entry.totalCount - 4) 项 · 点击查看全部")
                            .font(.system(size: 9.5, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.34))
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Large

private struct LargeTodoWidget: View {
    let entry: TodoEntry

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter
    }()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center, spacing: 7) {
                Text("待办")
                    .font(.system(size: 15, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.95))
                if entry.pendingCount > 0 {
                    CountBadge(count: entry.pendingCount)
                }
                Spacer(minLength: 0)
                Text(Self.dateFormatter.string(from: entry.date))
                    .font(.system(size: 10.5, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.38))
                AddTodoLink(size: 24)
            }
            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 1)
            if entry.displayItems.isEmpty {
                LargeEmptyState()
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(entry.visibleItems(limit: 11)) { item in
                        WidgetTodoRow(item: item, fontSize: 13, checkboxSize: 16)
                    }
                    Spacer(minLength: 0)
                    if entry.totalCount > 11 {
                        Text("还有 \(entry.totalCount - 11) 项 · 在 App 中查看全部")
                            .font(.system(size: 10, weight: .medium, design: .rounded))
                            .foregroundStyle(Color.white.opacity(0.34))
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

private struct LargeEmptyState: View {
    var body: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            Image(systemName: "checkmark.circle")
                .font(.system(size: 34, weight: .light))
                .foregroundStyle(Color.white.opacity(0.22))
            Text("没有待办")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.6))
            Text("点击右上角 ＋，在 App 里添加一条")
                .font(.system(size: 11))
                .foregroundStyle(Color.white.opacity(0.35))
            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Shared pieces

private struct CountBadge: View {
    let count: Int

    var body: some View {
        Text("\(count)")
            .font(.system(size: 10, weight: .semibold, design: .rounded))
            .foregroundStyle(widgetAccent)
            .padding(.horizontal, 5.5)
            .padding(.vertical, 1.5)
            .background(Capsule().fill(widgetAccent.opacity(0.18)))
    }
}

private struct AddTodoLink: View {
    let size: CGFloat

    var body: some View {
        Link(destination: URL(string: "todowidget://add")!) {
            Image(systemName: "plus")
                .font(.system(size: size * 0.45, weight: .semibold))
                .foregroundStyle(Color.white.opacity(0.88))
                .frame(width: size, height: size)
                .background(Circle().fill(Color.white.opacity(0.09)))
        }
    }
}

private struct AddTodoButton: View {
    var body: some View {
        Link(destination: URL(string: "todowidget://add")!) {
            HStack(spacing: 4) {
                Image(systemName: "plus")
                    .font(.system(size: 10, weight: .bold))
                Text("添加")
                    .font(.system(size: 11, weight: .semibold, design: .rounded))
            }
            .foregroundStyle(Color.black.opacity(0.78))
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Capsule().fill(widgetAccent))
        }
    }
}

private struct WidgetTodoRow: View {
    let item: TodoItem
    let fontSize: CGFloat
    let checkboxSize: CGFloat

    var body: some View {
        HStack(spacing: 7) {
            Button(intent: ToggleTodoIntent(todoID: item.id.uuidString)) {
                ZStack {
                    if item.done {
                        Circle()
                            .fill(widgetAccent.opacity(0.92))
                        Image(systemName: "checkmark")
                            .font(.system(size: checkboxSize * 0.5, weight: .heavy))
                            .foregroundStyle(Color.black.opacity(0.75))
                    } else {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.30), lineWidth: 1.4)
                    }
                }
                .frame(width: checkboxSize, height: checkboxSize)
                .frame(width: checkboxSize + 6, height: checkboxSize + 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            Text(item.title)
                .font(.system(size: fontSize, weight: .regular))
                .foregroundStyle(item.done ? Color.white.opacity(0.36) : Color.white.opacity(0.94))
                .strikethrough(item.done, color: Color.white.opacity(0.30))
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 0)
        }
    }
}
