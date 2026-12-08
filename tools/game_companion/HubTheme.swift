import SwiftUI

// The look in one place (revamp, 2026-10-24). Nothing uses this yet: the pages still use Noir and HubColor, and move over one page at a time,
// so adding it changes nothing on screen. Midnight is the default; Pure black is the High contrast switch (UserDefaults "hub.highContrast",
// to be set from Settings). Every text colour below is at least 4.5:1 against the surface it is meant for (measured on 2026-10-24).
enum HubTheme {
 static var highContrast: Bool { UserDefaults.standard.bool(forKey:"hub.highContrast") }

 static func hex(_ value: UInt32,_ opacity: Double = 1) -> Color {
  Color(red:Double((value >> 16) & 0xFF) / 255,green:Double((value >> 8) & 0xFF) / 255,blue:Double(value & 0xFF) / 255).opacity(opacity)
 }

 // Surfaces: layered blacks instead of shadows.
 static var red: Bool { UserDefaults.standard.object(forKey:"hub.redFront") as? Bool ?? true }   // Matthew's black-and-red look (2026-12-08)
 static var background: Color { hex(highContrast ? 0x000000 : (red ? 0x0D0607 : 0x141817)) }
 static var sidebar: Color { hex(highContrast ? 0x000000 : (red ? 0x0A0405 : 0x101413)) }
 static var card: Color { hex(highContrast ? 0x0A0C0B : (red ? 0x1A0F11 : 0x1D2420)) }
 static var line: Color { hex(highContrast ? 0x33403A : (red ? 0x342023 : 0x2C3631)) }
 // Controls: black with a visible outline (white in High contrast).
 static var control: Color { hex(highContrast ? 0x000000 : (red ? 0x120809 : 0x101413)) }
 static var controlOutline: Color { hex(highContrast ? 0xFFFFFF : (red ? 0x7A5559 : 0x76897E)) }

 // Text: off-white by default (pure white on pure black glares), pure white in High contrast.
 static var text: Color { hex(highContrast ? 0xFFFFFF : (red ? 0xF4F1F1 : 0xE8ECE5)) }
 static var subtext: Color { hex(highContrast ? 0xB8C4BC : (red ? 0xB0A6A7 : 0x9CAC9D)) }   // 8.4:1 on the card (Midnight), 9.6:1 (High contrast)

 // Small highlights only. Never the only signal: every status also has a word or an icon.
 static let crimson = hex(0xD94A63)
 static let blue = hex(0x4D8DFF)
 static let green = hex(0x87C895)
 static let amber = hex(0xDDB66D)
 static let teal = hex(0x83C9C0)   // Night Harbor's teal: only a subtle accent (the orb's halo while she listens)
 static let sage = hex(0x9CAC9D)

 // Orbs, one per member of the crew.
 static let orbClaude = amber
 static let orbRoxy = blue
 static let orbFriday = crimson

 // Spacing, shape and type sizes (points). Click targets are at least 44 high.
 static let pagePadding: CGFloat = 32
 static let cardPadding: CGFloat = 18
 static let cardRadius: CGFloat = 20
 static let gap: CGFloat = 14
 static let minTarget: CGFloat = 44
 static let titleSize: CGFloat = 28
 static let headingSize: CGFloat = 15
 static let bodySize: CGFloat = 14
 static let smallSize: CGFloat = 12.5
}
