import SwiftUI
import AppKit

final class HostModel: ObservableObject {
    @Published var focusRequest = 0

    func requestFocus() {
        focusRequest += 1
    }
}

struct HostView: View {
    @ObservedObject var store: TodoStore
    @ObservedObject var model: HostModel

    @State private var input: String = ""
    @State private var hoveredID: UUID?
    @FocusState private var inputFocused: Bool

    private let accent = Color(red: 0.47, green: 0.84, blue: 0.72)

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter
    }()

    var body: some View {
        ZStack {
            background
            VStack(spacing: 0) {
                header
                if store.displayItems.isEmpty {
                    emptyState
                } else {
                    list
                }
                inputBar
                desktopHint
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .preferredColorScheme(.dark)
        .onAppear {
            DispatchQueue.main.async {
                inputFocused = true
            }
        }
        .onChange(of: model.focusRequest) { _, _ in
            inputFocused = true
        }
    }

    private var background: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.10, green: 0.17, blue: 0.16),
                    Color(red: 0.055, green: 0.085, blue: 0.10)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Circle()
                .fill(accent.opacity(0.14))
                .frame(width: 320, height: 320)
                .blur(radius: 90)
                .offset(x: 170, y: -210)
            Circle()
                .fill(Color(red: 0.16, green: 0.36, blue: 0.56).opacity(0.18))
                .frame(width: 280, height: 280)
                .blur(radius: 90)
                .offset(x: -170, y: 250)
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 8) {
            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text("待办")
                        .font(.system(size: 20, weight: .semibold, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.96))
                    if store.pendingCount > 0 {
                        Text("\(store.pendingCount)")
                            .font(.system(size: 11, weight: .semibold, design: .rounded))
                            .foregroundStyle(accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Capsule().fill(accent.opacity(0.16)))
                    }
                }
                Text(Self.dateFormatter.string(from: Date()))
                    .font(.system(size: 11, weight: .regular, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.40))
            }
            Spacer(minLength: 0)
            if !store.doneItems.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        store.clearCompleted()
                    }
                } label: {
                    Text("清空已完成")
                        .font(.system(size: 11, weight: .medium, design: .rounded))
                        .foregroundStyle(Color.white.opacity(0.45))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            RoundedRectangle(cornerRadius: 6, style: .continuous)
                                .fill(Color.white.opacity(0.05))
                        )
                }
                .buttonStyle(.plain)
                .help("清空已完成的待办")
                .padding(.top, 3)
            }
        }
        .padding(.horizontal, 22)
        .padding(.top, 42)
        .padding(.bottom, 12)
    }

    private var emptyState: some View {
        VStack(spacing: 7) {
            Image(systemName: "checkmark.circle")
                .font(.system(size: 26, weight: .light))
                .foregroundStyle(Color.white.opacity(0.22))
            Text("暂无待办")
                .font(.system(size: 14, weight: .medium, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.55))
            Text("在下方输入，按回车添加")
                .font(.system(size: 11, weight: .regular, design: .rounded))
                .foregroundStyle(Color.white.opacity(0.30))
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var list: some View {
        ScrollView {
            LazyVStack(spacing: 2) {
                ForEach(store.displayItems) { item in
                    HostTodoRow(
                        item: item,
                        accent: accent,
                        isHovered: hoveredID == item.id,
                        onToggle: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                store.toggle(item)
                            }
                        },
                        onDelete: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                if hoveredID == item.id { hoveredID = nil }
                                store.delete(item)
                            }
                        }
                    )
                    .onHover { inside in
                        if inside {
                            hoveredID = item.id
                        } else if hoveredID == item.id {
                            hoveredID = nil
                        }
                    }
                    .transition(.asymmetric(
                        insertion: .opacity.combined(with: .move(edge: .top)),
                        removal: .opacity
                    ))
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 4)
            .animation(.easeInOut(duration: 0.2), value: store.items)
        }
        .scrollIndicators(.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var inputBar: some View {
        VStack(spacing: 0) {
            Rectangle()
                .fill(Color.white.opacity(0.07))
                .frame(height: 1)
            HStack(spacing: 9) {
                Image(systemName: "plus")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color.white.opacity(0.38))
                TextField(
                    "",
                    text: $input,
                    prompt: Text("添加一条待办…").foregroundColor(Color.white.opacity(0.34))
                )
                .textFieldStyle(.plain)
                .font(.system(size: 13.5))
                .foregroundStyle(Color.white.opacity(0.94))
                .focused($inputFocused)
                .onSubmit(submit)
                if !input.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                    Button(action: submit) {
                        Image(systemName: "plus")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color.black.opacity(0.75))
                            .frame(width: 24, height: 24)
                            .background(Circle().fill(accent))
                    }
                    .buttonStyle(.plain)
                    .help("添加（回车）")
                    .transition(.scale.combined(with: .opacity))
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 13)
            .animation(.easeInOut(duration: 0.15), value: input)
        }
    }

    private var desktopHint: some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "rectangle.3.group")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(accent)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                        .fill(accent.opacity(0.12))
                )
            VStack(alignment: .leading, spacing: 2) {
                Text("放到桌面")
                    .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                    .foregroundStyle(Color.white.opacity(0.80))
                Text("右键桌面空白处 → 编辑小组件 → 搜索「待办」")
                    .font(.system(size: 10.5))
                    .foregroundStyle(Color.white.opacity(0.42))
                    .lineLimit(2)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(Color.white.opacity(0.045))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.white.opacity(0.06), lineWidth: 1)
        )
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 16)
    }

    private func submit() {
        let title = input.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !title.isEmpty else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            store.add(title: title)
        }
        input = ""
        inputFocused = true
    }
}

private struct HostTodoRow: View {
    let item: TodoItem
    let accent: Color
    let isHovered: Bool
    let onToggle: () -> Void
    let onDelete: () -> Void

    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            Button(action: onToggle) {
                ZStack {
                    if item.done {
                        Circle()
                            .fill(accent.opacity(0.9))
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .heavy))
                            .foregroundStyle(Color.black.opacity(0.72))
                    } else {
                        Circle()
                            .strokeBorder(Color.white.opacity(0.28), lineWidth: 1.5)
                    }
                }
                .frame(width: 19, height: 19)
                .frame(width: 26, height: 26)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(item.done ? "标记为未完成" : "标记为完成")

            Text(item.title)
                .font(.system(size: 14))
                .foregroundStyle(item.done ? Color.white.opacity(0.36) : Color.white.opacity(0.93))
                .strikethrough(item.done, color: Color.white.opacity(0.30))
                .lineLimit(2)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button(action: onDelete) {
                Image(systemName: "xmark")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Color.white.opacity(0.6))
                    .frame(width: 22, height: 22)
                    .background(Circle().fill(Color.white.opacity(isHovered ? 0.10 : 0)))
            }
            .buttonStyle(.plain)
            .help("删除")
            .opacity(isHovered ? 1 : 0)
            .allowsHitTesting(isHovered)
        }
        .padding(.vertical, 7)
        .padding(.horizontal, 8)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(isHovered ? 0.055 : 0))
        )
        .contentShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}
