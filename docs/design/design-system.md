# Adaptive Clarity design system

Field Notes and the Temryva Monogram were approved for native implementation at the Phase 7D checkpoint. The SwiftUI implementation uses the appearance-aware `FieldNotes` asset namespace and shared paper, masthead, primary action and status components in `App/FieldNotes.swift`. Native build and visual verification are pending.

Field Notes applies Adaptive Clarity with a warm ruled-paper canvas, evergreen ink, pale mint and a small amber marker. Fine horizontal rules suggest a notebook. Cropped contour lines are reserved for the planner masthead and scenario entry. They suggest how study time fits around constraints. Content surfaces are solid and quiet, so data carries more visual weight than decoration.

## Semantic color roles

| Role | Light | Dark |
|---|---|---|
| Canvas | #EFEEE5 | #141D1B |
| Surface | #FFFDF6 | #202C28 |
| Text | #172B30 | #F3F3E9 |
| Secondary text | #4C6062 | #AFC0B5 |
| Primary action | #176052 | #9DE5BD |
| On primary action | #FFFDF6 | #172F27 |
| Masthead | #163B34 | #22483D |
| Masthead text | #F5F3DF | #F5F3DF |
| Success | #237A57 | #69D7A4 |
| Warning | #855300 | #FFD28B |
| Error | #BC3847 | #FF8290 |
| Separator | #D9DED1 | #40534A |

Contrast ratios calculated from sRGB relative luminance. Text on surface is 14.48:1 light and 12.95:1 dark. Secondary text is 5.71:1 on the light canvas and 7.59:1 on the dark surface. Action text is 7.29:1 and 9.76:1. Success is 5.17:1 and 8.16:1, warning is 6.38:1 and 10.22:1, and error is 5.44:1 and 6.09:1 on their respective surfaces. Ratios apply to solid token pairs. Test actual rendering on device and keep text off patterned regions. Status uses text and a distinct SF Symbol along with the color.

## Native component roles

- Use Dynamic Type system roles. Use a scoped serif system display face for the identity heading, standard system text for forms and tabular digits for minutes. Grow vertically at accessibility sizes.
- Spacing uses 4, 8, 12, 16, 24 and 32 pt. Standard cards use 16 pt corners. The masthead uses 22 pt. Native controls retain system shapes.
- Use one prominent action per state. Secondary actions use tint or outline. Keep native Save, Cancel, destructive confirmations and minimum 44 pt targets.
- Reuse an optional status label and report metric row across Planner and What-if. Use plain text and a next step in empty/error states. Keep charts limited to real available, required, scheduled and unscheduled values.
- A progress bar is decorative when nearby text already describes scheduled out of required. Provide an explicit combined accessibility value where the bar carries the metric. Omit the ratio when required minutes are zero or invalid. Clip visual ratios to their valid range and preserve exact numeric text.
- Group timeline rows by Gregorian date in the planner time zone. Show title, course, start/end and elapsed duration. Color is a redundant cue.

## Motion and accessibility

The masthead contours settle once on entry with a small translation over roughly 640 ms. The paper rules remain static. Reveal preview results with an 8 pt move and fade in about 230 ms. Interpolate the progress fill over about 440 ms between actual values. Preserve taps and scroll during transitions. No recurring animation or scroll-linked parallax is proposed. Use native navigation and disclosure motion where it already communicates direction.

Use the SwiftUI Reduce Motion environment value to remove translation and animated fill and to make the background static. Keep state and warning text available independently of movement. Add Dynamic Type stack layouts for metrics and What-if columns. Test accessibility text sizes, focus order, icon labels, Light and Dark Mode, contrast, touch targets and simulated Reduce Motion. Review manual VoiceOver separately from audit automation.

Apple guidance informs the proposed motion, layout and text scaling. [Motion](https://developer.apple.com/design/human-interface-guidelines/motion) · [Accessibility](https://developer.apple.com/design/human-interface-guidelines/accessibility) · [Typography](https://developer.apple.com/design/human-interface-guidelines/typography)
