import SwiftUI
import AppKit

// Base unit (2026-12-08). Matthew picked the "hardware" direction ("3rd seems interesting, expand upon that") and asked for
// "dark mode on all the time". The Helm becomes one dark piece of gear: a big screen shows the room you are in, pads along the
// bottom pick the room, and Friday sits on the right with the one orange Talk button.
// Rules: orange means only "you are here" or "Talk". Every page inside the screen is the same real page as before, so nothing
// new reads, sends, posts, spends or trades. Pages that lost their pad (Launchpad, Game, Accounts, Stream, Helper, Council)
// are still one ⌘K away. "Classic" in the top bar (or More > Base unit in the old look) switches between the two.
enum BaseUnit {
 static let body = HubTheme.hex(0x262624)
 static let bodyHi = HubTheme.hex(0x3A3A37)
 static let bodyLo = HubTheme.hex(0x0D0D0C)
 static let pad = HubTheme.hex(0x3A3A37)
 static let padDark = HubTheme.hex(0x161615)
 static let screen = HubTheme.hex(0x050505)
 static let bezel = HubTheme.hex(0x1A1A19)
 static let page = HubTheme.hex(0x151514)
 static let ink = HubTheme.hex(0xEEECE6)
 static let sub = HubTheme.hex(0xA9A7A1)
 static let orange = HubTheme.hex(0xFF5A1F)
 static let orangeDeep = HubTheme.hex(0xC23D0C)
 static let tape = HubTheme.hex(0xEFE3B8)
 static let tapeInk = HubTheme.hex(0x6B5A28)

 struct Pad: Identifiable {
  let id: String
  let name: String
  let icon: String
  let home: HubSection
  let rooms: [HubSection]
  let dark: Bool
  let help: String
 }

 // Six rooms. A pad owns every page listed in its rooms; the first is where a tap lands.
 static let pads: [Pad] = [
  Pad(id:"home",name:"home",icon:"house.fill",home:.home,rooms:[.home],dark:false,help:"Everything at a glance"),
  Pad(id:"friday",name:"friday",icon:"waveform",home:.friday,rooms:[.friday],dark:false,help:"Talk to Friday"),
  Pad(id:"core",name:"core",icon:"cpu",home:.hacking,rooms:[.hacking,.systems,.shield,.lab,.realFake,.crewStation],dark:false,help:"Your Mac, Guard, Lab and Verification"),
  Pad(id:"crew",name:"crew",icon:"person.3.fill",home:.jobs,rooms:[.jobs,.meeting],dark:false,help:"Jobs and the crew's messages"),
  Pad(id:"memory",name:"memory",icon:"brain.head.profile",home:.memory,rooms:[.memory],dark:false,help:"What Friday remembers"),
  Pad(id:"biz",name:"biz",icon:"dollarsign",home:.ecs,rooms:[.ecs,.store,.stocks],dark:true,help:"East Coast Social, the store and the practice stock bot"),
 ]

 static func pad(for section: HubSection) -> Pad? { pads.first { $0.rooms.contains(section) } }

 static func subTitle(_ section: HubSection) -> String {
  switch section {
  case .meeting: return "messages"
  case .ecs: return "east coast social"
  case .stocks: return "stock bot"
  default: return section.title.lowercased()
  }
 }
}

extension CompanionInterfaceView {
 var baseUnitShell: some View {
  GeometryReader { geo in
   VStack(spacing:hub.compact ? 12 : 16) {
    baseTopBar
    HStack(alignment:.top,spacing:18) {
     baseScreen
     if baseShowsColumn { baseFridayColumn.frame(width:262) }
    }
    .frame(maxHeight:.infinity)
    if hub.compact && hub.section != .friday { baseCompactBar }
    basePads
   }
   .padding(hub.compact ? 12 : 20)
   .background(
    RoundedRectangle(cornerRadius:26).fill(BaseUnit.body)
     .overlay(RoundedRectangle(cornerRadius:26).stroke(BaseUnit.bodyHi,lineWidth:1))
     .shadow(color:.black.opacity(0.6),radius:18,y:10)
   )
   .padding(hub.compact ? 6 : 12)
   .onAppear { hub.compact = geo.size.width < 900; hub.width = geo.size.width }
   .onChange(of:geo.size.width) { _,width in hub.compact = width < 900; hub.width = width }
   .sheet(isPresented:$hub.jumpPresented) { hubJumpSheet }
  }
  .background(BaseUnit.page)
  .preferredColorScheme(.dark)
 }

 // MARK: top bar

 var baseTopBar: some View {
  HStack(spacing:12) {
   Button { hubSelect(.home) } label: {
    HStack(alignment:.firstTextBaseline,spacing:8) {
     Text("helm").font(.system(size:23,weight:.heavy)).foregroundStyle(BaseUnit.ink)
     if !hub.compact { Text("base unit").font(.system(size:12,weight:.medium)).foregroundStyle(BaseUnit.sub) }
    }
   }
   .buttonStyle(.plain).accessibilityLabel("The Helm Home")
   Spacer(minLength:8)
   baseBarButton(hub.compact ? "" : "Jump to…  ⌘K",icon:"magnifyingglass") { hub.jumpQuery = ""; hub.jumpPresented = true }
    .keyboardShortcut("k",modifiers:.command)
    .accessibilityLabel("Jump to a page").help("Every page, including the ones without a pad (Command-K)")
   baseBarButton("",icon:"slider.horizontal.3") { c.showPanel = true }
    .keyboardShortcut(",",modifiers:.command)
    .accessibilityLabel("Settings").help("Settings (Command-comma)")
   baseBarButton(hub.compact ? "" : "Classic",icon:"arrow.uturn.backward") { hub.baseUnit = false }
    .accessibilityLabel("Switch to the classic Helm").help("Go back to the old Helm look. Switch back from More > Base unit.")
  }
  .padding(.horizontal,6)
 }

 func baseBarButton(_ title: String,icon: String,action: @escaping () -> Void) -> some View {
  Button(action:action) {
   HStack(spacing:7) {
    Image(systemName:icon).font(.system(size:13,weight:.semibold))
    if !title.isEmpty { Text(title).font(.system(size:12.5,weight:.medium)) }
   }
   .foregroundStyle(BaseUnit.ink)
   .padding(.horizontal,12).frame(minWidth:44,minHeight:36)
   .background(BaseUnit.pad,in:RoundedRectangle(cornerRadius:10))
   .overlay(RoundedRectangle(cornerRadius:10).stroke(BaseUnit.bodyLo,lineWidth:1))
  }
  .buttonStyle(.plain)
 }

 // MARK: screen

 var baseRoomName: String { (BaseUnit.pad(for:hub.section)?.name ?? hub.section.title.lowercased()).uppercased() }

 var baseScreen: some View {
  VStack(spacing:0) {
   HStack {
    Text(baseRoomName).font(.system(size:11,weight:.medium,design:.monospaced)).tracking(1).foregroundStyle(BaseUnit.sub)
    Spacer()
    TimelineView(.everyMinute) { t in
     Text(t.date,format:.dateTime.hour().minute()).font(.system(size:11,weight:.bold,design:.monospaced)).foregroundStyle(BaseUnit.orange)
    }
   }
   .padding(.horizontal,16).padding(.top,10).padding(.bottom,8)
   baseSubTabs
   Group {
    if hub.section == .home { simpleHome } else { hubContent }
   }
   .frame(maxWidth:.infinity,maxHeight:.infinity)
   .id(hub.section)
   .transition(.opacity)
  }
  .background(BaseUnit.screen)
  .clipShape(RoundedRectangle(cornerRadius:14))
  .padding(7)
  .background(BaseUnit.bezel,in:RoundedRectangle(cornerRadius:19))
  .overlay(RoundedRectangle(cornerRadius:19).stroke(Color.black,lineWidth:1.5))
 }

 // Rooms with more than one page get a row of small tabs at the top of the screen.
 @ViewBuilder var baseSubTabs: some View {
  if let pad = BaseUnit.pad(for:hub.section), pad.rooms.count > 1 {
   if pad.id == "core" {
    deckHackNav
   } else {
    HStack(spacing:6) {
     ForEach(pad.rooms) { section in baseSubTab(section) }
     Spacer(minLength:0)
    }
    .padding(.horizontal,14).padding(.bottom,8)
   }
  }
 }

 func baseSubTab(_ section: HubSection) -> some View {
  let on = hub.section == section
  return Button { hubSelect(section) } label: {
   Text(BaseUnit.subTitle(section)).font(.system(size:12,weight:on ? .bold : .medium,design:.monospaced))
    .foregroundStyle(on ? Color.white : BaseUnit.sub)
    .padding(.horizontal,12).frame(minHeight:30)
    .background(on ? BaseUnit.orange : BaseUnit.pad,in:RoundedRectangle(cornerRadius:7))
  }
  .buttonStyle(.plain)
  .accessibilityLabel(BaseUnit.subTitle(section)).accessibilityAddTraits(on ? .isSelected : [])
 }

 // MARK: Friday column

 // Home and Friday's own page already show her orb and Talk button, so the column steps aside there (as the old dock did).
 // New beginning's review, 2026-12-08: the friday pad showed two orbs and two Talk buttons.
 var baseShowsColumn: Bool { !hub.compact && hub.section != .friday && hub.section != .home }

 // Narrow window: no room for the column, so Talk and the ask line sit in one slim bar above the pads.
 var baseCompactBar: some View {
  HStack(spacing:10) {
   Button { mainAction() } label: {
    Image(systemName:mainIcon).font(.system(size:14,weight:.bold)).foregroundStyle(Color.white)
     .frame(width:52,height:40)
     .background(RoundedRectangle(cornerRadius:10).fill(live.running || c.listening ? BaseUnit.orangeDeep : BaseUnit.orange))
   }
   .buttonStyle(.plain).disabled(DesignPreview.enabled)
   .accessibilityLabel(baseTalkWords).help(baseTalkWords)
   baseAskLine
  }
 }

 var baseAskLine: some View {
  HStack(spacing:8) {
   Text("friday>").font(.system(size:12,weight:.bold,design:.monospaced)).foregroundStyle(BaseUnit.orange).accessibilityHidden(true)
   TextField("ask anything",text:$hub.query).textFieldStyle(.plain).font(.system(size:13,design:.monospaced)).onSubmit { hubAskFromBar() }
    .accessibilityLabel("Ask Friday")
  }
  .padding(.horizontal,12).frame(height:40)
  .background(BaseUnit.screen,in:RoundedRectangle(cornerRadius:10))
  .overlay(RoundedRectangle(cornerRadius:10).stroke(Color.black,lineWidth:1))
 }

 var baseTalkWords: String {
  c.tab == 0 ? (live.running ? "Stop Friday" : "Talk to Friday") : (c.listening ? "Stop listening" : "Talk to Friday")
 }

 var baseFridayColumn: some View {
  VStack(alignment:.leading,spacing:14) {
   TimelineView(.animation(minimumInterval:1.0/30.0,paused:reduceMotion)) { timeline in
    let now = timeline.date
    let state = orbState(at:now)
    VStack(spacing:4) {
     FridayOrb(state:state,t:now.timeIntervalSinceReferenceDate,level:orbLevel(at:now),size:84,animated:!reduceMotion,showsPicker:false)
      .frame(maxWidth:.infinity)
     Text(deckStateWords(state)).font(.system(size:12,design:.monospaced)).foregroundStyle(BaseUnit.sub)
    }
   }
   Button { mainAction() } label: {
    HStack(spacing:10) {
     Image(systemName:mainIcon).font(.system(size:13,weight:.bold))
     Text(baseTalkWords).font(.system(size:15,weight:.heavy))
    }
    .foregroundStyle(Color.white)
    .frame(maxWidth:.infinity,minHeight:52)
    .background(RoundedRectangle(cornerRadius:14).fill(live.running || c.listening ? BaseUnit.orangeDeep : BaseUnit.orange))
    .overlay(RoundedRectangle(cornerRadius:14).stroke(BaseUnit.orangeDeep,lineWidth:2))
    .shadow(color:.black.opacity(0.45),radius:3,y:3)
   }
   .buttonStyle(.plain).disabled(DesignPreview.enabled)
   .accessibilityLabel(baseTalkWords)
   .help(c.tab == 0 ? (live.running ? "Stop the live session" : "Start the live session: shares your mic and screen with Google while it runs") : "Talk")
   VStack(alignment:.leading,spacing:6) {
    Text("DOING NOW").font(.system(size:10.5,weight:.medium,design:.monospaced)).tracking(1.2).foregroundStyle(BaseUnit.sub)
    ForEach(Array(deckDoingLines.enumerated()),id:\.offset) { _,line in
     Text(line).font(.system(size:12.5)).foregroundStyle(BaseUnit.ink).fixedSize(horizontal:false,vertical:true)
    }
   }
   Spacer(minLength:0)
   baseAskLine
  }
  .padding(14)
  .background(BaseUnit.bodyLo.opacity(0.35),in:RoundedRectangle(cornerRadius:16))
 }

 // MARK: pads

 var basePadHeight: CGFloat { hub.compact ? 62 : 78 }

 var basePads: some View {
  LazyVGrid(columns:Array(repeating:GridItem(.flexible(),spacing:12),count:hub.compact ? 4 : 8),spacing:12) {
   ForEach(Array(BaseUnit.pads.enumerated()),id:\.element.id) { index,pad in basePad(pad,number:index + 1) }
   baseReservedPad
   baseAddPad
  }
 }

 func basePad(_ pad: BaseUnit.Pad,number: Int) -> some View {
  let on = BaseUnit.pad(for:hub.section)?.id == pad.id
  return Button { hubSelect(pad.home) } label: {
   VStack(alignment:.leading,spacing:0) {
    HStack {
     Text("⌘\(number)").font(.system(size:10,design:.monospaced)).foregroundStyle(on ? Color.white.opacity(0.8) : BaseUnit.sub)
     Spacer()
     Image(systemName:pad.icon).font(.system(size:13,weight:.semibold))
    }
    Spacer(minLength:6)
    Text(pad.name).font(.system(size:14,weight:.bold))
   }
   .foregroundStyle(on ? Color.white : BaseUnit.ink)
   .padding(10)
   .frame(maxWidth:.infinity,minHeight:basePadHeight,maxHeight:basePadHeight)
   .background(RoundedRectangle(cornerRadius:12).fill(on ? BaseUnit.orange : (pad.dark ? BaseUnit.padDark : BaseUnit.pad)))
   .overlay(RoundedRectangle(cornerRadius:12).stroke(on ? BaseUnit.orangeDeep : BaseUnit.bodyLo,lineWidth:1.5))
   .shadow(color:.black.opacity(0.45),radius:2,y:2)
   .contentShape(RoundedRectangle(cornerRadius:12))
  }
  .buttonStyle(.plain)
  .keyboardShortcut(KeyEquivalent(Character(String(number))),modifiers:.command)
  .accessibilityLabel(pad.name).accessibilityAddTraits(on ? .isSelected : [])
  .help("\(pad.help) (Command-\(number))")
 }

 // Saved for later: masking tape over a blank pad. Nothing lives behind it.
 var baseReservedPad: some View {
  ZStack {
   RoundedRectangle(cornerRadius:12).fill(BaseUnit.pad)
   Text("reserved").font(.system(size:11,design:.monospaced)).foregroundStyle(BaseUnit.tapeInk)
    .frame(maxWidth:.infinity).padding(.vertical,7)
    .background(BaseUnit.tape)
    .shadow(color:.black.opacity(0.3),radius:1,y:1)
    .padding(.horizontal,-12)
    .rotationEffect(.degrees(-8))
  }
  .frame(maxWidth:.infinity,minHeight:basePadHeight,maxHeight:basePadHeight)
  .clipShape(RoundedRectangle(cornerRadius:12))
  .overlay(RoundedRectangle(cornerRadius:12).stroke(BaseUnit.bodyLo,lineWidth:1.5))
  .accessibilityElement(children:.ignore)
  .accessibilityLabel("Reserved pad, empty for now")
  .help("Reserved for later")
 }

 var baseAddPad: some View {
  Button { hub.addPadOpen = true } label: {
   Image(systemName:"plus").font(.system(size:22,weight:.medium)).foregroundStyle(BaseUnit.sub)
    .frame(maxWidth:.infinity,minHeight:basePadHeight,maxHeight:basePadHeight)
    .overlay(RoundedRectangle(cornerRadius:12).strokeBorder(BaseUnit.sub.opacity(0.5),style:StrokeStyle(lineWidth:1.5,dash:[5,4])))
    .contentShape(RoundedRectangle(cornerRadius:12))
  }
  .buttonStyle(.plain)
  .accessibilityLabel("Add a module")
  .help("Add a module")
  .popover(isPresented:$hub.addPadOpen) {
   VStack(alignment:.leading,spacing:8) {
    Text("Add a module").font(.system(size:15,weight:.bold))
    Text("A new room takes the next free pad, so nothing you know moves. Ask Friday to build one: it's made on a test branch and only goes live after your OK.")
     .font(.system(size:13)).fixedSize(horizontal:false,vertical:true)
   }
   .padding(16).frame(width:300)
  }
 }
}
