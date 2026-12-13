import SwiftUI

enum FieldNotes {
  static let paper = Color("FieldNotes/paper")
  static let surface = Color("FieldNotes/surface")
  static let ink = Color("FieldNotes/ink")
  static let secondary = Color("FieldNotes/secondary")
  static let primary = Color("FieldNotes/primary")
  static let onPrimary = Color("FieldNotes/onPrimary")
  static let forest = Color("FieldNotes/forest")
  static let rule = Color("FieldNotes/rule")
  static let success = Color("FieldNotes/success")
  static let warning = Color("FieldNotes/warning")
  static let error = Color("FieldNotes/error")
  static let mint = Color("FieldNotes/mint")
  static let cream = Color("FieldNotes/cream")
  static let spacing: CGFloat = 16
  static let corner: CGFloat = 22
  static let transition = Animation.easeInOut(duration: 0.23)

}

extension View {
  func fieldNotesList() -> some View {
    scrollContentBackground(.hidden)
      .background(FieldNotesPaper())
      .tint(FieldNotes.primary)
  }
}

private struct FieldNotesPaper: View {
  var body: some View {
    FieldNotes.paper
      .overlay {
        Canvas { context, size in
          var rules = Path()
          for y in stride(from: CGFloat(0), to: size.height, by: CGFloat(28)) {
            rules.move(to: CGPoint(x: 0, y: y))
            rules.addLine(to: CGPoint(x: size.width, y: y))
          }
          context.stroke(rules, with: .color(FieldNotes.rule.opacity(0.52)), lineWidth: 1)
        }
      }
      .ignoresSafeArea()
      .accessibilityHidden(true)
      .allowsHitTesting(false)
  }
}

struct FieldNotesMasthead: View {
  let eyebrow: String
  let title: String
  let detail: String
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dynamicTypeSize) private var typeSize
  @State private var settled = false

  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      if !typeSize.isAccessibilitySize {
        Text(eyebrow)
          .font(.caption.weight(.semibold))
          .foregroundStyle(FieldNotes.mint)
          .fixedSize(horizontal: false, vertical: true)
      }
      Text(title)
        .font(.system(.title, design: .serif).weight(.semibold))
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(typeSize.isAccessibilitySize
          ? "field-notes-accessibility-heading" : "field-notes-heading")
      Text(detail).font(.subheadline).fixedSize(horizontal: false, vertical: true)
    }
    .foregroundStyle(FieldNotes.cream)
    .frame(maxWidth: .infinity, alignment: .leading)
    .padding(FieldNotes.spacing)
    .background {
      FieldNotes.forest.overlay(alignment: .trailing) {
        Canvas { context, size in
          let origin = CGPoint(x: size.width * 0.97, y: size.height * 0.95)
          for ring in 1...8 {
            let radius = CGFloat(ring) * 18
            let box = CGRect(x: origin.x - radius, y: origin.y - radius * 0.45,
                             width: radius * 2, height: radius * 0.9)
            context.stroke(Path(ellipseIn: box), with: .color(FieldNotes.mint.opacity(0.17)),
                           lineWidth: 1)
          }
        }
        .frame(width: 148)
        .offset(x: settled || reduceMotion ? 0 : 12)
        .opacity(settled || reduceMotion ? 1 : 0.65)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
      }
    }
    .clipShape(RoundedRectangle(cornerRadius: FieldNotes.corner))
    .onAppear {
      withAnimation(reduceMotion ? nil : .easeOut(duration: 0.64)) { settled = true }
    }
  }
}

struct FieldNotesPrimaryAction: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    ActionLabel(configuration: configuration)
  }

  private struct ActionLabel: View {
    let configuration: ButtonStyleConfiguration
    @Environment(\.isEnabled) private var enabled
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
      configuration.label
        .font(.body.weight(.semibold))
        .fixedSize(horizontal: false, vertical: true)
        .foregroundStyle(FieldNotes.onPrimary)
        .frame(maxWidth: .infinity, minHeight: 44)
        .padding(.horizontal, 12)
        .padding(.vertical, typeSize.isAccessibilitySize ? 8 : 0)
        .background(FieldNotes.primary, in: RoundedRectangle(cornerRadius: 12))
        .opacity(!enabled ? 0.46 : configuration.isPressed ? 0.8 : 1)
    }
  }
}

struct FieldNotesStatus: View {
  let title: String
  let symbol: String
  let color: Color

  var body: some View {
    Label(title, systemImage: symbol)
      .font(.headline)
      .foregroundStyle(color)
      .fixedSize(horizontal: false, vertical: true)
  }
}
