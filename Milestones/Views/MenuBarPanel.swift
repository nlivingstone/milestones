import AppKit
import SwiftUI

private enum MenuMetrics {
    static let width: CGFloat = 332
    static let inset: CGFloat = 16
    static let highlightInset: CGFloat = 8
    static let section: CGFloat = 12
    static let tight: CGFloat = 6
    static let rowRadius: CGFloat = 8
    static let cardRadius: CGFloat = 10
}

struct MenuBarPanel: View {
    @Environment(AppModel.self) private var model
    @State private var hoveredID: UUID?
    @State private var copied = false
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if model.preferences.hasCompletedSetup, model.selectedMilestone != nil {
                content
            } else {
                setupPrompt
            }
        }
        .frame(width: MenuMetrics.width)
        .background(MenuBarMaterial())
        .focusable()
        .focused($isFocused)
        .focusEffectDisabled()
        .onAppear {
            isFocused = true
            model.isMenuBarPanelOpen = true
        }
        .onDisappear {
            model.isMenuBarPanelOpen = false
        }
        .onMoveCommand(perform: moveSelection)
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 0) {
            if model.preferences.milestones.count > 1 {
                milestoneSwitcher
            } else {
                singleHeader
            }

            hero
            unitStrip
            nextMilestone
            recentMilestones
            footer
        }
    }

    private var milestoneSwitcher: some View {
        VStack(spacing: 2) {
            ForEach(model.preferences.milestones) { milestone in
                Button {
                    model.selectMilestone(milestone.id)
                } label: {
                    HStack(spacing: 10) {
                        iconWell(milestone.icon, selected: isSelected(milestone))
                        Text(milestone.displayTitle)
                            .font(.system(size: 13, weight: isSelected(milestone) ? .semibold : .regular))
                            .foregroundStyle(.primary)
                            .lineLimit(1)
                        Spacer(minLength: 8)
                        Text(model.compactElapsed(for: milestone))
                            .font(.system(size: 12, weight: .medium, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 7)
                    .background(rowBackground(for: milestone), in: RoundedRectangle(cornerRadius: MenuMetrics.rowRadius, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: MenuMetrics.rowRadius, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("Show \(milestone.displayTitle)")
                .contextMenu {
                    Button("Edit…") {
                        model.selectMilestone(milestone.id)
                        WindowPresenter.shared.showSettings()
                    }
                }
                .onHover { hovering in
                    hoveredID = hovering ? milestone.id : (hoveredID == milestone.id ? nil : hoveredID)
                }
            }
        }
        .padding(.horizontal, MenuMetrics.highlightInset)
        .padding(.top, 10)
        .padding(.bottom, 4)
    }

    private var singleHeader: some View {
        HStack(spacing: 10) {
            if let milestone = model.selectedMilestone {
                iconWell(milestone.icon, selected: true)
                Text(milestone.displayTitle)
                    .font(.system(size: 13, weight: .semibold))
            }
            Spacer()
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.top, 14)
        .padding(.bottom, 2)
    }

    private var hero: some View {
        VStack(alignment: .leading, spacing: MenuMetrics.tight) {
            HStack(alignment: .lastTextBaseline, spacing: 8) {
                Text(model.headline)
                    .font(.system(size: 48, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .animation(.snappy(duration: 0.28), value: model.headline)
                Text(model.headlineUnit)
                    .font(.system(size: 18, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
                    .padding(.bottom, 6)
                    .contentTransition(.opacity)
                    .animation(.snappy(duration: 0.22), value: model.headlineUnit)
                Spacer(minLength: 0)
            }

            HStack(alignment: .center, spacing: 8) {
                Text(sinceLabel)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Spacer(minLength: 8)
                Text(model.elapsed.clock)
                    .font(.system(size: 12, weight: .medium, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
                copyButton
            }
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.top, 10)
        .padding(.bottom, MenuMetrics.section)
        .frame(height: 96, alignment: .topLeading)
    }

    private var unitStrip: some View {
        HStack(spacing: 0) {
            ForEach(Array(unitItems.enumerated()), id: \.offset) { index, item in
                if index > 0 {
                    Divider()
                        .frame(height: 28)
                        .opacity(0.45)
                }
                VStack(spacing: 3) {
                    Text(item.value)
                        .font(.system(size: 16, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.28), value: item.value)
                    Text(item.label)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 10)
        .background(.quaternary.opacity(0.42), in: RoundedRectangle(cornerRadius: MenuMetrics.cardRadius, style: .continuous))
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.bottom, MenuMetrics.section)
    }

    private var nextMilestone: some View {
        let progress = model.milestoneProgress
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("Next")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                Text(progress.next?.title ?? "All milestones reached")
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Spacer(minLength: 8)
                if let date = progress.nextDate {
                    Text(RelativeTime.until(date, from: model.now))
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }

            ProgressView(value: progress.fraction)
                .progressViewStyle(.linear)
                .tint(.accentColor)
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.bottom, MenuMetrics.section)
        .frame(height: 48, alignment: .top)
    }

    private var recentMilestones: some View {
        let achieved = Array(
            model.milestoneProgress.achieved
                .sorted {
                    ($0.date(from: model.since) ?? .distantPast) > ($1.date(from: model.since) ?? .distantPast)
                }
                .prefix(2)
        )
        return VStack(alignment: .leading, spacing: 7) {
            Text("Reached")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)

            ForEach(0..<2, id: \.self) { index in
                Group {
                    if index < achieved.count {
                        let milestone = achieved[index]
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.green)
                                .frame(width: 14)
                            Text(milestone.title)
                                .font(.system(size: 12))
                            Spacer()
                            if let date = milestone.date(from: model.since) {
                                Text(date, format: .dateTime.month(.abbreviated).day())
                                    .font(.system(size: 11))
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    } else if index == 0 && achieved.isEmpty {
                        Text("No milestones reached yet")
                            .font(.system(size: 12))
                            .foregroundStyle(.tertiary)
                    } else {
                        Color.clear
                    }
                }
                .frame(maxWidth: .infinity, minHeight: 16, maxHeight: 16, alignment: .leading)
            }
        }
        .padding(.horizontal, MenuMetrics.inset)
        .padding(.bottom, MenuMetrics.section)
        .frame(height: 68, alignment: .top)
    }

    private var footer: some View {
        VStack(spacing: 0) {
            Divider()
                .opacity(0.55)
            HStack(spacing: 16) {
                Button {
                    model.addMilestone()
                    WindowPresenter.shared.showSettings()
                } label: {
                    Label("Add", systemImage: "plus")
                }
                .help("Add milestone")

                Spacer()

                Button {
                    WindowPresenter.shared.showSettings()
                } label: {
                    Image(systemName: "gearshape")
                }
                .help("Settings")
                .keyboardShortcut(",", modifiers: .command)

                Button {
                    NSApplication.shared.terminate(nil)
                } label: {
                    Image(systemName: "power")
                }
                .help("Quit")
                .keyboardShortcut("q", modifiers: .command)
            }
            .buttonStyle(.borderless)
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(.secondary)
            .padding(.horizontal, MenuMetrics.inset)
            .padding(.vertical, 10)
        }
    }

    private var setupPrompt: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Milestones")
                .font(.system(size: 16, weight: .semibold))
            Text("Choose a date and time to count from. The elapsed time stays in your menu bar.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
            HStack {
                Button("Set Up…") {
                    WindowPresenter.shared.showOnboarding()
                }
                .keyboardShortcut(.defaultAction)
                Spacer()
                Button("Quit") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .padding(.top, 4)
        }
        .padding(MenuMetrics.inset)
    }

    private var copyButton: some View {
        Button {
            model.copyElapsed()
            copied = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
                copied = false
            }
        } label: {
            Image(systemName: copied ? "checkmark" : "doc.on.doc")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(copied ? Color.green : Color.secondary)
                .frame(width: 20, height: 20)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(copied ? "Copied" : "Copy elapsed time")
    }

    private var sinceLabel: String {
        "Since \(AppModel.mediumDate.string(from: model.since))"
    }

    private var unitItems: [(value: String, label: String)] {
        let elapsed = model.elapsed
        if elapsed.years > 0 {
            return [
                ("\(elapsed.years)", elapsed.years == 1 ? "year" : "years"),
                ("\(elapsed.months)", elapsed.months == 1 ? "month" : "months"),
                ("\(elapsed.days)", elapsed.days == 1 ? "day" : "days"),
                (String(format: "%02d", elapsed.hours), "hrs")
            ]
        }
        return [
            ("\(elapsed.months)", elapsed.months == 1 ? "month" : "months"),
            ("\(elapsed.totalDays)", elapsed.totalDays == 1 ? "day" : "days"),
            (String(format: "%02d", elapsed.hours), "hrs"),
            (String(format: "%02d", elapsed.minutes), "min")
        ]
    }

    private func iconWell(_ symbol: String, selected: Bool) -> some View {
        MilestoneIconImage(symbol: symbol, size: 11)
            .foregroundStyle(selected ? Color.accentColor : Color.secondary)
            .frame(width: 24, height: 24)
            .background(
                (selected ? Color.accentColor.opacity(0.14) : Color.primary.opacity(0.06)),
                in: RoundedRectangle(cornerRadius: 6, style: .continuous)
            )
    }

    private func rowBackground(for milestone: TrackedMilestone) -> Color {
        if isSelected(milestone) {
            return Color.accentColor.opacity(0.14)
        }
        if hoveredID == milestone.id {
            return Color.primary.opacity(0.06)
        }
        return Color.clear
    }

    private func isSelected(_ milestone: TrackedMilestone) -> Bool {
        model.selectedMilestone?.id == milestone.id
    }

    private func moveSelection(_ direction: MoveCommandDirection) {
        let items = model.preferences.milestones
        guard items.count > 1, let current = model.selectedMilestone,
              let index = items.firstIndex(where: { $0.id == current.id }) else { return }

        switch direction {
        case .up:
            model.selectMilestone(items[max(index - 1, 0)].id)
        case .down:
            model.selectMilestone(items[min(index + 1, items.count - 1)].id)
        default:
            break
        }
    }
}

private struct MenuBarMaterial: NSViewRepresentable {
    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .menu
        view.blendingMode = .behindWindow
        view.state = .active
        view.isEmphasized = true
        return view
    }

    func updateNSView(_ nsView: NSVisualEffectView, context: Context) {
        nsView.material = .menu
        nsView.blendingMode = .behindWindow
        nsView.state = .active
    }
}
