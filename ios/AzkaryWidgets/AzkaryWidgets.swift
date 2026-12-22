import SwiftUI
import WidgetKit

@main
struct AzkaryWidgets: WidgetBundle {
  var body: some Widget {
    WirdNowWidget()
    DailyDhikrWidget()
  }
}

struct PlanEntry: TimelineEntry {
  let date: Date
  let plan: WidgetPlan?
}

struct PlanProvider: TimelineProvider {
  /// متى يتغير ما تعرضه هذه الودجت / When this widget's content changes
  let changes: (WidgetPlan) -> [Date]

  func placeholder(in context: Context) -> PlanEntry {
    PlanEntry(date: Date(), plan: WidgetPlan.load())
  }

  func getSnapshot(in context: Context, completion: @escaping (PlanEntry) -> Void) {
    completion(placeholder(in: context))
  }

  func getTimeline(in context: Context, completion: @escaping (Timeline<PlanEntry>) -> Void) {
    let now = Date()
    guard let plan = WidgetPlan.load() else {
      return completion(Timeline(entries: [PlanEntry(date: now, plan: nil)], policy: .never))
    }
    // بضعة أيام تكفي، ثم يطلب النظام ما بعدها
    // A few days are enough; the system then asks for the next ones
    let next = changes(plan).filter { $0 > now }
    let entries = ([now] + next.prefix(12)).map { PlanEntry(date: $0, plan: plan) }
    completion(Timeline(entries: entries, policy: next.count > 12 ? .atEnd : .never))
  }
}

// MARK: - ورد الآن

struct WirdNowWidget: Widget {
  var body: some WidgetConfiguration {
    // لا يُغيَّر هذا الاسم بعد النشر / Never rename after release
    StaticConfiguration(
      kind: "WirdNowWidget",
      provider: PlanProvider { $0.wirds.map(\.date) }
    ) { entry in
      if let plan = entry.plan, let wird = plan.wirds.current(at: entry.date) {
        WirdNowView(wird: wird, label: plan.label)
          .environment(\.layoutDirection, plan.rtl ? .rightToLeft : .leftToRight)
          .widgetURL(URL(string: wird.url))
      } else {
        OpenAppView()
      }
    }
    .configurationDisplayName("wirdNow")
    .description("wirdNowDescription")
    .supportedFamilies([.systemSmall, .systemMedium])
    .withoutSystemMargins()
  }
}

struct WirdNowView: View {
  let wird: WirdMoment
  let label: String

  @Environment(\.widgetFamily) private var family
  @Environment(\.colorScheme) private var scheme

  private var palette: Palette { .named(wird.colors, scheme) }
  private var logo: KufiLogo { KufiLogo(progress: wird.progress, palette: palette) }

  var body: some View {
    content
      .accessibilityElement(children: .combine)
      .widgetBackground(palette.background)
  }

  @ViewBuilder
  private var content: some View {
    if family == .systemSmall {
      VStack(alignment: .leading, spacing: 0) {
        logo
        Spacer(minLength: 0)
        Text(wird.title).font(.kufam(16, weight: 600)).foregroundColor(palette.text)
          .lineLimit(2).minimumScaleFactor(0.75)
        Text(wird.count).font(.kufam(13)).foregroundColor(palette.muted)
          .lineLimit(1).minimumScaleFactor(0.75).padding(.top, 3)
      }
      .padding(16)
      .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    } else {
      HStack(spacing: 20) {
        VStack(alignment: .leading, spacing: 4) {
          Text(label).font(.kufam(13)).foregroundColor(palette.muted).lineLimit(1)
          Text(wird.title).font(.kufam(20, weight: 600)).foregroundColor(palette.text)
            .lineLimit(2).minimumScaleFactor(0.75)
          Text(wird.count).font(.kufam(16)).foregroundColor(palette.text)
            .lineLimit(1).minimumScaleFactor(0.75)
          if !wird.action.isEmpty {
            Text(wird.action).font(.kufam(13, weight: 600)).foregroundColor(palette.accent)
              .lineLimit(1).padding(.top, 6)
          }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        logo.frame(width: 132)
      }
      .padding(.vertical, 16)
      .padding(.horizontal, 20)
      .frame(maxHeight: .infinity)
    }
  }
}

// MARK: - ذكر اليوم

struct DailyDhikrWidget: Widget {
  var body: some WidgetConfiguration {
    // لا يُغيَّر هذا الاسم بعد النشر / Never rename after release
    StaticConfiguration(
      kind: "DailyDhikrWidget",
      provider: PlanProvider { ($0.dhikrs.map(\.date) + $0.wirds.map(\.date)).sorted() }
    ) { entry in
      if let plan = entry.plan, let dhikr = plan.dhikrs.current(at: entry.date) {
        DailyDhikrView(dhikr: dhikr, colors: plan.wirds.current(at: entry.date)?.colors)
          .environment(\.layoutDirection, plan.rtl ? .rightToLeft : .leftToRight)
          .widgetURL(URL(string: dhikr.url))
      } else {
        OpenAppView()
      }
    }
    .configurationDisplayName("dailyDhikr")
    .description("dailyDhikrDescription")
    .supportedFamilies([.systemMedium])
    .withoutSystemMargins()
  }
}

struct DailyDhikrView: View {
  let dhikr: DhikrMoment
  let colors: String?

  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let palette = Palette.named(colors, scheme)
    VStack(alignment: .leading, spacing: 4) {
      Text(dhikr.place).font(.kufam(13)).foregroundColor(palette.muted).lineLimit(1)
      AyahText(text: dhikr.text, color: palette.text)
    }
    .padding(.vertical, 14)
    .padding(.horizontal, 20)
    .accessibilityElement(children: .combine)
    .widgetBackground(palette.background)
  }
}
