// The Mac widget: the focus timer and today's tasks. It's an extension of its own inside the app (build.sh puts it in
// Contents/PlugIns), sandboxed as macOS wants it, and only reads the file the app writes (FocusGlance.swift).

import SwiftUI
import WidgetKit

@main struct FocusWidgets: WidgetBundle {
    var body: some Widget { FocusWidget() }
}

struct FocusWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "focus", provider: Provider()) { FocusEntryView(entry: $0) }
            .configurationDisplayName("Focus")
            .description("Your timer and today's tasks")
            .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct FocusEntry: TimelineEntry { let date: Date; let glance: FocusGlance }

/// Reads the file when the app says something changed. What's known ahead is one more entry each: the timer reaching its
/// end, and midnight, when today starts at zero.
private struct Provider: TimelineProvider {
    private func read() -> FocusGlance {
        // the sandbox gives the widget a home of its own; the file is in yours
        guard let home = getpwuid(getuid())?.pointee.pw_dir,
              let data = FileManager.default.contents(atPath: String(cString: home) + "/" + FocusGlance.file),
              let glance = try? JSONDecoder().decode(FocusGlance.self, from: data) else { return FocusGlance() }
        return glance
    }
    func placeholder(in context: Context) -> FocusEntry { FocusEntry(date: Date(), glance: FocusGlance()) }
    func getSnapshot(in context: Context, completion: @escaping (FocusEntry) -> Void) { completion(FocusEntry(date: Date(), glance: read())) }
    func getTimeline(in context: Context, completion: @escaping (Timeline<FocusEntry>) -> Void) {
        let now = Date(), glance = read()
        let midnight = Calendar.current.nextDate(after: now, matching: DateComponents(hour: 0, minute: 0), matchingPolicy: .nextTime)
        let later = [glance.running ? glance.ends : nil, midnight].compactMap { $0 }.filter { $0 > now }.sorted()
        completion(Timeline(entries: ([now] + later).map { FocusEntry(date: $0, glance: glance) }, policy: .never))
    }
}

private struct FocusEntryView: View {
    let entry: FocusEntry
    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetRenderingMode) private var mode
    @Environment(\.colorScheme) private var scheme
    var body: some View {
        FocusGlanceView(glance: entry.glance, now: entry.date, wide: family == .systemMedium, plain: mode != .fullColor)
            .containerBackground(FocusGlanceView.color((scheme == .dark ? entry.glance.dark : entry.glance.light).paper), for: .widget)
            .widgetURL(URL(string: FocusGlance.scheme + "://focus"))
    }
}
