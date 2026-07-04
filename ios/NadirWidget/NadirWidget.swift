import SwiftUI
import WidgetKit

@main
struct NadirWidgetBundle: WidgetBundle {
    var body: some Widget {
        ColdestPointWidget()
    }
}

/// Le point le plus froid de la nuit, sur l'écran d'accueil.
/// Un tap ouvre la station.
struct ColdestPointWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "NadirColdestPoint", provider: Provider()) { entry in
            ColdestPointView(plan: entry.plan, layout: entry.layout)
                .containerBackground(for: .widget) { Theme.ink }
        }
        .configurationDisplayName("Point le plus froid")
        .description("L'heure du minimum de la nuit et sa courbe.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct Entry: TimelineEntry {
    let date: Date
    let plan: AlarmPlan?
    var layout: ColdestPointView.Layout = .small
}

struct Provider: TimelineProvider {

    func placeholder(in context: Context) -> Entry {
        Entry(date: .now, plan: .demo, layout: layout(for: context))
    }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        let plan = activePlan() ?? (context.isPreview ? .demo : nil)
        completion(Entry(date: .now, plan: plan, layout: layout(for: context)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let layout = layout(for: context)
        guard let plan = activePlan() else {
            // En veille : l'app relancera les timelines au prochain réglage
            completion(Timeline(entries: [Entry(date: .now, plan: nil, layout: layout)], policy: .never))
            return
        }
        // Alarme posée : l'entrée expire au passage du point le plus froid
        let entries = [
            Entry(date: .now, plan: plan, layout: layout),
            Entry(date: plan.time.addingTimeInterval(60), plan: nil, layout: layout),
        ]
        completion(Timeline(entries: entries, policy: .atEnd))
    }

    private func activePlan() -> AlarmPlan? {
        guard let plan = PlanStore().load(), plan.time > .now else { return nil }
        return plan
    }

    private func layout(for context: Context) -> ColdestPointView.Layout {
        context.family == .systemMedium ? .medium : .small
    }
}

#Preview("Réglée · small", as: .systemSmall) {
    ColdestPointWidget()
} timeline: {
    Entry(date: .now, plan: .demo, layout: .small)
}

#Preview("Réglée · medium", as: .systemMedium) {
    ColdestPointWidget()
} timeline: {
    Entry(date: .now, plan: .demo, layout: .medium)
}

#Preview("En veille · medium", as: .systemMedium) {
    ColdestPointWidget()
} timeline: {
    Entry(date: .now, plan: nil, layout: .medium)
}
