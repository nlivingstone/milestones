import SwiftUI
import WidgetKit

struct MilestoneProvider: TimelineProvider {
    func placeholder(in context: Context) -> MilestoneEntry {
        MilestoneEntry(date: Date(), snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (MilestoneEntry) -> Void) {
        let snapshot = context.isPreview ? .preview : WidgetSnapshotStore.load()
        completion(MilestoneEntry(date: Date(), snapshot: snapshot))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<MilestoneEntry>) -> Void) {
        let snapshot = WidgetSnapshotStore.load()
        let now = Date()
        var entries: [MilestoneEntry] = []
        for offset in 0..<8 {
            let date = Calendar.current.date(byAdding: .minute, value: offset * 15, to: now) ?? now
            entries.append(MilestoneEntry(date: date, snapshot: snapshot))
        }
        let refresh = Calendar.current.date(byAdding: .minute, value: 15, to: now) ?? now.addingTimeInterval(900)
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}

struct SelectedMilestoneWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.neil.milestones.selected", provider: MilestoneProvider()) { entry in
            SelectedMilestoneWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetBackground()
                }
        }
        .configurationDisplayName("Milestone")
        .description("The milestone currently selected in the menu bar.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .containerBackgroundRemovable(true)
        .milestonesHostBackground()
    }
}

struct AllMilestonesWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.neil.milestones.all", provider: MilestoneProvider()) { entry in
            AllMilestonesWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetBackground()
                }
        }
        .configurationDisplayName("All Milestones")
        .description("Every milestone and its elapsed time.")
        .supportedFamilies([.systemMedium, .systemLarge])
        .containerBackgroundRemovable(true)
        .milestonesHostBackground()
    }
}

struct MilestoneDetailWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "com.neil.milestones.detail", provider: MilestoneProvider()) { entry in
            MilestoneDetailWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    WidgetBackground()
                }
        }
        .configurationDisplayName("Milestone Detail")
        .description("Days, breakdown, and the next milestone.")
        .supportedFamilies([.systemLarge])
        .containerBackgroundRemovable(true)
        .milestonesHostBackground()
    }
}

@main
struct MilestonesWidgetBundle: WidgetBundle {
    var body: some Widget {
        SelectedMilestoneWidget()
        AllMilestonesWidget()
        MilestoneDetailWidget()
    }
}
