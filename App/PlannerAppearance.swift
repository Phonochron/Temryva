import SwiftUI
import UIKit

enum PlannerAppearance {
  static let background = Color(uiColor: UIColor { traits in
    traits.userInterfaceStyle == .dark
      ? UIColor(white: 0.045, alpha: 1)
      : UIColor(white: 0.965, alpha: 1)
  })
  static let ink = Color(uiColor: .label)
  static let accent = Color(uiColor: UIColor { traits in
    if traits.userInterfaceStyle == .dark {
      return traits.accessibilityContrast == .high
        ? UIColor(red: 240 / 255, green: 191 / 255, blue: 174 / 255, alpha: 1)
        : UIColor(red: 230 / 255, green: 170 / 255, blue: 146 / 255, alpha: 1)
    }
    return traits.accessibilityContrast == .high
      ? UIColor(red: 115 / 255, green: 54 / 255, blue: 34 / 255, alpha: 1)
      : UIColor(red: 139 / 255, green: 69 / 255, blue: 47 / 255, alpha: 1)
  })
  static let onAccent = Color(uiColor: UIColor { traits in
    traits.userInterfaceStyle == .dark
      ? UIColor(red: 33 / 255, green: 19 / 255, blue: 14 / 255, alpha: 1)
      : .white
  })
  static let sessionSurface = Color(uiColor: .secondarySystemGroupedBackground)
  static let feedback = Animation.smooth(duration: 0.22)
}

struct PlannerTitle: View {
  let title: String
  let identifier: String

  var body: some View {
    Text(title)
      .font(.system(.largeTitle, design: .serif))
      .fixedSize(horizontal: false, vertical: true)
      .accessibilityAddTraits(.isHeader)
      .accessibilityIdentifier(identifier)
      .padding(.vertical, 6)
  }
}

struct PlannerActionLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .foregroundStyle(PlannerAppearance.onAccent)
      .fixedSize(horizontal: false, vertical: true)
      .frame(maxWidth: .infinity, minHeight: 44)
  }
}

struct PlannerTitleRow: ViewModifier {
  func body(content: Content) -> some View {
    content
      .listRowInsets(EdgeInsets(top: 10, leading: 0, bottom: 7, trailing: 0))
      .listRowBackground(Color.clear)
      .listRowSeparator(.hidden)
  }
}

struct PlannerSurface: ViewModifier {
  func body(content: Content) -> some View {
    content
      .scrollContentBackground(.hidden)
      .background(PlannerAppearance.background)
  }
}

struct PlannerStatus: View {
  let title: String
  let symbol: String

  var body: some View {
    Label {
      Text(title)
        .fixedSize(horizontal: false, vertical: true)
    } icon: {
      Image(systemName: symbol)
        .accessibilityHidden(true)
    }
    .font(.headline)
  }
}
