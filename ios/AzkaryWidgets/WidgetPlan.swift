import Foundation

/// ما يكتبه `widget_plan.dart` / What `widget_plan.dart` writes
struct WidgetPlan: Decodable {
  let rtl: Bool
  let label: String
  let wirds: [WirdMoment]
  let dhikrs: [DhikrMoment]

  static func load() -> WidgetPlan? {
    guard
      let json = UserDefaults(suiteName: "group.com.alheekmah.azkaryapp")?.string(forKey: "plan")
    else { return nil }
    return try? JSONDecoder().decode(WidgetPlan.self, from: Data(json.utf8))
  }
}

protocol Moment: Decodable {
  /// بالمللي ثانية / In milliseconds
  var at: Double { get }
}

extension Moment {
  var date: Date { Date(timeIntervalSince1970: at / 1000) }
}

struct WirdMoment: Moment {
  let at: Double
  let colors: String
  let title: String
  let count: String
  let action: String
  let progress: Double
  let url: String
}

struct DhikrMoment: Moment {
  let at: Double
  let place: String
  let text: String
  let url: String
}

extension Array where Element: Moment {
  func current(at date: Date) -> Element? {
    last { $0.date <= date } ?? first
  }
}
