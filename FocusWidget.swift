// The Mac widgets: the focus timer and today's tasks, in a few designs. They're an extension of its own inside the app
// (build.sh puts it in Contents/PlugIns), sandboxed as macOS wants it, and only read what the app writes (FocusGlance.swift).

import SwiftUI
import WidgetKit

@main struct FocusWidgets: WidgetBundle {
    var body: some Widget { FocusWidget(); RingWidget(); PetWidget(); TasksWidget(); SeasonWidget() }
}

struct FocusWidget: Widget { var body: some WidgetConfiguration { widget(.focus) } }
struct RingWidget: Widget { var body: some WidgetConfiguration { widget(.ring) } }
struct PetWidget: Widget { var body: some WidgetConfiguration { widget(.pet).contentMarginsDisabled() } }
struct TasksWidget: Widget { var body: some WidgetConfiguration { widget(.tasks) } }
struct SeasonWidget: Widget { var body: some WidgetConfiguration { widget(.season).contentMarginsDisabled() } }

private func widget(_ d: FocusDesign) -> some WidgetConfiguration {
    StaticConfiguration(kind: d.rawValue, provider: Provider(design: d)) { FocusEntryView(design: d, entry: $0) }
        .configurationDisplayName(d.title)
        .description(d.about)
        .supportedFamilies([.systemSmall, .systemMedium])
}

struct FocusEntry: TimelineEntry { let date: Date; let glance: FocusGlance }

/// Reads the file when the app says something changed. What's known ahead is one more entry each: the timer reaching its
/// end, and midnight, when today starts at zero. The ring gets one a minute, never more than 120.
private struct Provider: TimelineProvider {
    let design: FocusDesign
    private func read() -> FocusGlance {
        guard let data = try? Data(contentsOf: FocusGlance.home.appendingPathComponent(FocusGlance.file)),
              let glance = try? JSONDecoder().decode(FocusGlance.self, from: data) else { return FocusGlance() }
        return glance
    }
    func placeholder(in context: Context) -> FocusEntry { FocusEntry(date: Date(), glance: FocusGlance()) }
    func getSnapshot(in context: Context, completion: @escaping (FocusEntry) -> Void) { completion(FocusEntry(date: Date(), glance: read())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusEntry>) -> Void) {
        let now = Date(), glance = read()
        let midnight = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)
        var later = [glance.running ? glance.ends : nil, midnight].compactMap { $0 }
        if design == .ring, glance.running, let end = glance.ends, end > now {
            let step = max(60, end.timeIntervalSince(now) / 120)
            later += stride(from: step, to: end.timeIntervalSince(now), by: step).map { end.addingTimeInterval(-$0) }
        }
        completion(Timeline(entries: ([now] + later.filter { $0 > now }.sorted()).map { FocusEntry(date: $0, glance: glance) }, policy: .never))
    }
}

private struct FocusEntryView: View {
    let design: FocusDesign
    let entry: FocusEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    var body: some View {
        FocusGlanceView(design: design, glance: entry.glance, now: entry.date, wide: family == .systemMedium, plain: mode != .fullColor)
            .containerBackground(for: .widget) { FocusBackground(design: design, glance: entry.glance, wide: family == .systemMedium) }
            .widgetURL(URL(string: FocusGlance.scheme + "://focus"))
    }
}
