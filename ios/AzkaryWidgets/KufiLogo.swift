import SwiftUI

/// شعار «أذكاري» تمتلئ مربعاته بقدر ما اكتمل، كما في التطبيق
/// The wordmark, its squares filling with progress, as in the app
struct KufiLogo: View {
  let progress: Double
  let palette: Palette

  var body: some View {
    Canvas { context, size in
      let cell = size.width / 20
      let filled = Int((min(max(progress, 0), 1) * Double(Self.cells.count)).rounded())
      for (index, (x, y, isAccent)) in Self.cells.enumerated() {
        let isFilled = index < filled
        let side = cell * (isFilled ? 1.05 : 0.34)
        let square = CGRect(
          x: (x + 0.5) * cell - side / 2, y: (y + 0.5) * cell - side / 2,
          width: side, height: side)
        let color =
          isFilled ? (isAccent ? palette.accent : palette.text) : palette.muted.opacity(0.55)
        context.fill(Path(square), with: .color(color))
      }
    }
    .aspectRatio(20 / 9, contentMode: .fit)
    .environment(\.layoutDirection, .leftToRight)
    .accessibilityHidden(true)
  }

  // نسخة من kufi_logo_cells.dart، ويتحقق اختبار من تطابقهما
  // A copy of kufi_logo_cells.dart; a test keeps them equal
  static let cells: [(CGFloat, CGFloat, Bool)] = [
    (19, 0, false), (19, 1, false), (19, 2, false), (19, 3, false), (19, 4, false), (19, 5, false), (19, 6, false), (14, 2, false),
    (14, 3, false), (14, 4, false), (15, 4, false), (16, 4, false), (17, 4, false), (17, 5, false), (17, 6, false), (16, 6, false),
    (15, 6, false), (14, 6, false), (16, 2, true), (12, 2, false), (11, 2, false), (10, 2, false), (10, 3, false), (10, 4, false),
    (11, 4, false), (12, 4, false), (12, 5, false), (12, 6, false), (11, 6, false), (10, 6, false), (9, 6, false), (8, 6, false),
    (8, 5, false), (8, 4, false), (8, 3, false), (8, 2, false), (8, 1, false), (8, 0, false), (17, 0, true), (16, 0, true),
    (15, 0, true), (14, 0, true), (13, 0, true), (12, 0, true), (11, 0, true), (10, 0, true), (6, 2, false), (6, 3, false),
    (6, 4, false), (6, 5, false), (6, 6, false), (5, 6, false), (4, 6, false), (4, 2, false), (4, 1, false), (4, 0, false),
    (3, 0, false), (2, 0, false), (2, 1, false), (2, 2, false), (2, 3, false), (2, 4, false), (2, 5, false), (2, 6, false),
    (1, 6, false), (0, 6, false), (0, 5, false), (0, 4, false), (0, 0, true), (0, 1, true), (19, 8, true), (18, 8, true),
    (17, 8, true), (16, 8, true), (15, 8, true), (14, 8, true), (13, 8, true), (12, 8, true), (11, 8, true), (10, 8, true),
    (9, 8, true), (8, 8, true), (7, 8, true), (6, 8, true), (5, 8, true), (4, 8, true), (3, 8, true), (2, 8, true),
    (1, 8, true), (0, 8, true),
  ]
}
