import SwiftUI
import WidgetKit

/// ألوان أوقات اليوم من app_colors.dart / The day's palettes of app_colors.dart
struct Palette {
  let background: Color
  let text: Color
  let muted: Color
  let accent: Color

  private init(_ background: UInt32, _ text: UInt32, _ muted: UInt32, _ accent: UInt32) {
    self.background = Color(hex: background)
    self.text = Color(hex: text)
    self.muted = Color(hex: muted)
    self.accent = Color(hex: accent)
  }

  static let fajr = Palette(0xE9EDF0, 0x1F2E3A, 0x52626E, 0x3A5F7D)
  static let day = Palette(0xF5EFE7, 0x263A29, 0x5A6656, 0x41644A)
  static let evening = Palette(0xF3E3D3, 0x3B2418, 0x705444, 0xA3481F)
  static let night = Palette(0x16211B, 0xEDE6D8, 0xA9B5A6, 0x8DB596)

  static func named(_ name: String?, _ scheme: ColorScheme) -> Palette {
    switch name {
    case "fajr": return fajr
    case "day": return day
    case "evening": return evening
    case "night": return night
    default: return scheme == .dark ? night : day
    }
  }
}

extension Color {
  fileprivate init(hex: UInt32) {
    self.init(
      .sRGB,
      red: Double(hex >> 16 & 0xFF) / 255,
      green: Double(hex >> 8 & 0xFF) / 255,
      blue: Double(hex & 0xFF) / 255)
  }
}

extension Font {
  static func kufam(_ size: CGFloat, weight: Int = 400) -> Font {
    let wght = 0x7767_6874
    let descriptor = UIFontDescriptor(fontAttributes: [
      .name: "Kufam-Regular",
      UIFontDescriptor.AttributeName(rawValue: kCTFontVariationAttribute as String): [wght: weight],
    ])
    return Font(UIFont(descriptor: descriptor, size: size))
  }
}

/// آية كاملة دائماً: يصغر الخط حتى تتسع، ولا يُقطع منها شيء
/// Always the whole ayah: the font shrinks to fit and nothing is cut
struct AyahText: View {
  let text: String
  let color: Color

  private static let fontName = "KFGQPCHAFSUthmanicScript-Regula"

  var body: some View {
    GeometryReader { area in
      let size = Self.fitting(text, in: area.size)
      Text(text)
        .font(.custom(Self.fontName, fixedSize: size))
        .lineSpacing(size * 0.15)
        .foregroundColor(color)
        .multilineTextAlignment(.leading)
        .minimumScaleFactor(0.5)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }
    .environment(\.layoutDirection, .rightToLeft)
  }

  private static func fitting(_ text: String, in area: CGSize) -> CGFloat {
    let sizes = stride(from: CGFloat(23), through: 12, by: -0.5)
    return sizes.first { size in
      guard let font = UIFont(name: fontName, size: size) else { return true }
      let style = NSMutableParagraphStyle()
      style.lineSpacing = size * 0.15
      let bounds = (text as NSString).boundingRect(
        with: CGSize(width: area.width, height: .greatestFiniteMagnitude),
        options: [.usesLineFragmentOrigin, .usesFontLeading],
        attributes: [.font: font, .paragraphStyle: style], context: nil)
      return bounds.height <= area.height
    } ?? 12
  }
}

extension View {
  @ViewBuilder
  func widgetBackground(_ color: Color) -> some View {
    if #available(iOS 17.0, *) {
      containerBackground(color, for: .widget)
    } else {
      background(color)
    }
  }
}

extension WidgetConfiguration {
  /// الهوامش من التصميم لا من النظام / Margins come from the design
  func withoutSystemMargins() -> some WidgetConfiguration {
    if #available(iOS 17.0, *) {
      return contentMarginsDisabled()
    } else {
      return self
    }
  }
}

/// قبل أول فتح للتطبيق لا يوجد ما يُعرض / Nothing to show before the first launch
struct OpenAppView: View {
  @Environment(\.colorScheme) private var scheme

  var body: some View {
    let palette = Palette.named(nil, scheme)
    VStack(spacing: 12) {
      KufiLogo(progress: 1, palette: palette).frame(maxWidth: 126)
      Text("openApp").font(.kufam(13)).foregroundColor(palette.muted)
        .multilineTextAlignment(.center)
    }
    .padding(16)
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .widgetBackground(palette.background)
  }
}
