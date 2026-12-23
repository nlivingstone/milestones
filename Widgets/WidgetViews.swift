import SwiftUI
import WidgetKit

struct MilestoneEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

extension WidgetSnapshot {
    static let preview = WidgetSnapshot(
        milestones: [
            TrackedMilestone(
                title: "HRT",
                since: Calendar.current.date(from: DateComponents(year: 2026, month: 3, day: 31)) ?? Date(),
                icon: "syringe.fill"
            ),
            TrackedMilestone(
                title: "Smoke-free",
                since: Calendar.current.date(from: DateComponents(year: 2026, month: 12, day: 23)) ?? Date(),
                icon: MilestoneIcon.cigaretteSymbol
            )
        ],
        selectedID: nil,
        displayFormat: .monthsDaysTotal,
        customFormat: "{months}M {days}D ({total_days})",
        updatedAt: Date()
    )
}

struct WidgetBackground: View {
    var body: some View {
        Color.clear
    }
}

struct SelectedMilestoneWidgetView: View {
    @Environment(\.widgetFamily) private var environmentFamily
    var familyOverride: WidgetFamily? = nil
    let entry: MilestoneEntry

    private var family: WidgetFamily { familyOverride ?? environmentFamily }

    var body: some View {
        if let milestone = entry.snapshot.selectedMilestone {
            switch family {
            case .systemMedium:
                medium(milestone)
            default:
                small(milestone)
            }
        } else {
            emptyState
        }
    }

    private func small(_ milestone: TrackedMilestone) -> some View {
        let elapsed = ElapsedTime.between(milestone.since, entry.date)
        return VStack(alignment: .leading, spacing: 8) {
            header(milestone)
            Spacer(minLength: 0)
            Text(headline(elapsed))
                .font(.system(size: 42, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(headlineUnit(elapsed))
                .font(.system(size: 13, weight: .medium, design: .rounded))
                .foregroundStyle(.secondary)
            Text(compact(elapsed))
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(.secondary)
        }
        .foregroundStyle(.primary)
    }

    private func medium(_ milestone: TrackedMilestone) -> some View {
        let elapsed = ElapsedTime.between(milestone.since, entry.date)
        let progress = MilestoneProgress.make(start: milestone.since, now: entry.date)
        return HStack(alignment: .center, spacing: 16) {
            VStack(alignment: .leading, spacing: 6) {
                header(milestone)
                Spacer(minLength: 0)
                Text(headline(elapsed))
                    .font(.system(size: 44, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(headlineUnit(elapsed))
                    .font(.system(size: 14, weight: .medium, design: .rounded))
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 8)
            VStack(alignment: .leading, spacing: 8) {
                Text(compact(elapsed))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(sinceText(milestone.since))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                if let next = progress.next {
                    Text("Next  \(next.title)")
                        .font(.system(size: 12, weight: .medium))
                    ProgressView(value: progress.fraction)
                        .tint(Color(red: 0.93, green: 0.84, blue: 0.62))
                }
            }
            .frame(maxWidth: 150, alignment: .leading)
        }
        .foregroundStyle(.primary)
    }
}

struct AllMilestonesWidgetView: View {
    @Environment(\.widgetFamily) private var environmentFamily
    var familyOverride: WidgetFamily? = nil
    let entry: MilestoneEntry

    private var family: WidgetFamily { familyOverride ?? environmentFamily }

    var body: some View {
        let limit = family == .systemLarge ? 6 : 3
        let milestones = Array(entry.snapshot.milestones.prefix(limit))
        let isLarge = family == .systemLarge
        VStack(alignment: .leading, spacing: isLarge ? 14 : 10) {
            Text("Milestones")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
            if milestones.isEmpty {
                emptyState
            } else {
                ForEach(milestones) { milestone in
                    let elapsed = ElapsedTime.between(milestone.since, entry.date)
                    HStack(spacing: 10) {
                        MilestoneIconImage(symbol: milestone.icon, size: isLarge ? 14 : 12)
                            .foregroundStyle(Color(red: 0.93, green: 0.84, blue: 0.62))
                            .frame(width: isLarge ? 28 : 22, height: isLarge ? 28 : 22)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(milestone.displayTitle)
                                .font(.system(size: isLarge ? 15 : 13, weight: .medium))
                                .lineLimit(1)
                            if isLarge {
                                Text(compact(elapsed))
                                    .font(.system(size: 11, weight: .medium, design: .rounded))
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                        }
                        Spacer()
                        Text(rowValue(elapsed))
                            .font(.system(size: isLarge ? 15 : 13, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 0)
            }
        }
        .foregroundStyle(.primary)
    }
}

struct MilestoneDetailWidgetView: View {
    let entry: MilestoneEntry

    var body: some View {
        if let milestone = entry.snapshot.selectedMilestone {
            let elapsed = ElapsedTime.between(milestone.since, entry.date)
            let progress = MilestoneProgress.make(start: milestone.since, now: entry.date)
            let achieved = Array(
                progress.achieved
                    .sorted { ($0.date(from: milestone.since) ?? .distantPast) > ($1.date(from: milestone.since) ?? .distantPast) }
                    .prefix(3)
            )
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    header(milestone)
                    Spacer()
                    Text(compact(elapsed))
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }

                HStack(alignment: .lastTextBaseline, spacing: 8) {
                    Text(headline(elapsed))
                        .font(.system(size: 52, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(headlineUnit(elapsed))
                        .font(.system(size: 18, weight: .medium, design: .rounded))
                        .foregroundStyle(.secondary)
                }

                Text(sinceText(milestone.since))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                HStack(spacing: 0) {
                    unit("\(elapsed.months)", elapsed.months == 1 ? "month" : "months")
                    unit("\(elapsed.totalDays)", elapsed.totalDays == 1 ? "day" : "days")
                    unit(String(format: "%02d", elapsed.hours), "hrs")
                    unit(String(format: "%02d", elapsed.minutes), "min")
                }
                .padding(.vertical, 8)
                .background(.primary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10, style: .continuous))

                if let next = progress.next {
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Next  \(next.title)")
                                .font(.system(size: 12, weight: .semibold))
                            Spacer()
                            if let date = progress.nextDate {
                                Text(RelativeTime.until(date, from: entry.date))
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                        }
                        ProgressView(value: progress.fraction)
                            .tint(Color(red: 0.93, green: 0.84, blue: 0.62))
                    }
                }

                if !achieved.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(achieved) { item in
                            HStack {
                                Image(systemName: "checkmark")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color(red: 0.55, green: 0.82, blue: 0.58))
                                Text(item.title)
                                    .font(.system(size: 12))
                                Spacer()
                            }
                        }
                    }
                }
                Spacer(minLength: 0)
            }
            .foregroundStyle(.primary)
        } else {
            emptyState
        }
    }

    private func unit(_ value: String, _ label: String) -> some View {
        VStack(spacing: 2) {
            Text(value)
                .font(.system(size: 16, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
    }
}

private var emptyState: some View {
    VStack(alignment: .leading, spacing: 6) {
        Text("Milestones")
            .font(.system(size: 15, weight: .semibold))
        Text("Open the app to add a date.")
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
        Spacer(minLength: 0)
    }
    .foregroundStyle(.primary)
}

private func header(_ milestone: TrackedMilestone) -> some View {
    HStack(spacing: 6) {
        MilestoneIconImage(symbol: milestone.icon, size: 11)
            .foregroundStyle(Color(red: 0.93, green: 0.84, blue: 0.62))
        Text(milestone.displayTitle)
            .font(.system(size: 12, weight: .semibold))
            .lineLimit(1)
    }
}

private func headline(_ elapsed: ElapsedTime) -> String {
    if elapsed.isFuture { return "Soon" }
    if elapsed.totalDays >= 1 { return "\(elapsed.totalDays)" }
    if elapsed.hours >= 1 { return "\(elapsed.hours)" }
    return "\(max(elapsed.minutes, 0))"
}

private func headlineUnit(_ elapsed: ElapsedTime) -> String {
    if elapsed.isFuture { return "until start" }
    if elapsed.totalDays >= 1 { return elapsed.totalDays == 1 ? "day" : "days" }
    if elapsed.hours >= 1 { return elapsed.hours == 1 ? "hour" : "hours" }
    return elapsed.minutes == 1 ? "minute" : "minutes"
}

private func compact(_ elapsed: ElapsedTime) -> String {
    DisplayFormat.monthsDaysTotal.render(elapsed, customTemplate: "", showSeconds: false)
}

private func rowValue(_ elapsed: ElapsedTime) -> String {
    if elapsed.totalDays >= 1 {
        return elapsed.totalDays == 1 ? "1 day" : "\(elapsed.totalDays) days"
    }
    if elapsed.hours >= 1 {
        return elapsed.hours == 1 ? "1 hour" : "\(elapsed.hours) hours"
    }
    return "\(elapsed.minutes) min"
}

private func sinceText(_ date: Date) -> String {
    let formatter = DateFormatter()
    formatter.dateStyle = .medium
    formatter.timeStyle = .none
    return "Since \(formatter.string(from: date))"
}
