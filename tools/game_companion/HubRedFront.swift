import SwiftUI
import AppKit

// Red front (2026-12-08). Matthew sent his own black-and-red "THE HELM" design, then picked a mix of two mockups: Friday as a big
// glowing orb in the middle ("Stage") with frosted tiles down both sides ("Glass"), and asked for smoother colour fades.
// His four things sit on the home screen: talk to Friday / give her a job, control everything from one place, the practice robots,
// and the crew. Rules carried over from the calm rooms: every number is real and says where it came from; a missing read says so
// instead of showing zero; the crew's dots come from their own newest posts; nothing here sends, posts, spends or trades
// (the Friday box sends a PRIVATE message on this Mac, the same as the friday room's box; "Tune with Friday" only types a draft).
// Every other room is the same real page as in the base unit, shown inside a glass panel. "Base unit" in the top bar switches back.
enum RedFront {
 static let bg = HubTheme.hex(0x060304)
 static let red = HubTheme.hex(0xFF3B41)
 static let redHi = HubTheme.hex(0xFF4A50)
 static let redLo = HubTheme.hex(0xC81E26)
 static let ink = HubTheme.hex(0xF4F1F1)
 static let sub = HubTheme.hex(0xA8A0A1)
 static let good = HubTheme.hex(0x6FF0A6)
 static let warn = HubTheme.hex(0xF5B04B)

 struct Tab: Identifiable { let id: String; let name: String; let home: HubSection; let key: Character }
 // The top tabs reuse the base unit's rooms, so each one lands on the same calm front page. ⌘ numbers match the base unit's pads
 // (Robots is new, so it takes ⌘8). The practice robots get their own tab; the money tab keeps ECS and the store.
 static let tabs: [Tab] = [
  Tab(id:"today",name:"Home",home:.home,key:"1"),
  Tab(id:"friday",name:"Friday",home:.friday,key:"2"),
  Tab(id:"money",name:"Money",home:.ecs,key:"3"),
  Tab(id:"robots",name:"Robots",home:.stocks,key:"8"),
  Tab(id:"crew",name:"Team",home:.jobs,key:"4"),
  Tab(id:"mac",name:"Mac",home:.shield,key:"5"),
  Tab(id:"memory",name:"Memory",home:.memory,key:"6"),
  Tab(id:"chat",name:"Chat",home:.meeting,key:"9"),   // the crew chat as a main tab (Matthew, 2026-12-08: "you guys should be using this frequently")
  Tab(id:"group",name:"Group",home:.meeting,key:"7"),   // the private 4-person group chat (Matthew, 2026-12-10), GroupChat.swift
 ]

 // Each crew desk gets its own colour and letter, the same every time.
 // Pages Matthew doesn't use, cleared from the red look (2026-12-08: "clear useless tabs"). Hidden, not deleted: the base unit still
 // has every one, and "Base unit" in the top bar brings them back.
 static let hidden: Set<HubSection> = [.game,.stream,.lab,.realFake,.council,.hacking,.crewStation]
 static func shows(_ section: HubSection) -> Bool { !BaseUnit.red || !hidden.contains(section) }

 static func tabID(for section: HubSection) -> String? {
  if section == .stocks { return "robots" }
  if section == .meeting { return "chat" }
  return BaseUnit.pad(for:section)?.id
 }

 static func crewColor(_ name: String) -> Color {
  switch name {
  case "Friday": return red
  case "Roxy": return HubTheme.hex(0xA78BFA)
  case "NB2": return HubTheme.hex(0x60A5FA)
  case "New beginning": return HubTheme.hex(0x2DD4BF)
  default: return HubTheme.hex(0xF59E0B)
  }
 }
 static func crewLetter(_ name: String) -> String { name == "New beginning" ? "N" : (name == "LC-Pixels" ? "P" : String(name.prefix(1))) }
 static func crewShort(_ name: String) -> String { name == "New beginning" ? "New beg." : (name == "LC-Pixels" ? "Pixels" : name) }
}

// One soft frosted tile: lit from the top, fading toward the bottom.
struct RedGlass: ViewModifier {
 var radius: CGFloat = 22
 func body(content: Content) -> some View {
  content
   .background(
    RoundedRectangle(cornerRadius:radius)
     .fill(LinearGradient(colors:[Color.white.opacity(0.063),Color.white.opacity(0.027),Color.white.opacity(0.012)],startPoint:.top,endPoint:.bottom))
   )
   .overlay(
    RoundedRectangle(cornerRadius:radius)
     .stroke(LinearGradient(colors:[Color.white.opacity(0.14),Color.white.opacity(0.05)],startPoint:.top,endPoint:.bottom),lineWidth:1)
   )
   .shadow(color:.black.opacity(0.35),radius:15,y:10)
 }
}
extension View { func redGlass(_ radius: CGFloat = 22) -> some View { modifier(RedGlass(radius:radius)) } }

// Tiles drift up and fade in when a screen opens, one after another. Off when Reduce Motion is on.
struct RedAppear: ViewModifier {
 let delay: Double
 // A small object, not @State: a command-line build can't expand SwiftUI's @State macro.
 final class Box: ObservableObject { @Published var shown = false }
 @StateObject private var box = Box()
 @Environment(\.accessibilityReduceMotion) private var reduceMotion
 func body(content: Content) -> some View {
  content
   .opacity(box.shown || reduceMotion ? 1 : 0)
   .offset(y:box.shown || reduceMotion ? 0 : 10)
   .onAppear { withAnimation(.easeOut(duration:0.55).delay(delay)) { box.shown = true } }
 }
}
extension View { func redAppear(_ delay: Double) -> some View { modifier(RedAppear(delay:delay)) } }

extension CompanionInterfaceView {
 // MARK: shell

 var redFrontShell: some View {
  GeometryReader { geo in
   ZStack {
    redBackdrop
    VStack(spacing:0) {
     redTopBar
     Group {
      if hub.section == .home && !basePrivateShowing { redHome } else { redRoomPanel }
     }
     .frame(maxWidth:.infinity,maxHeight:.infinity)
     .id("\(hub.section.rawValue)-\(baseShowsFront)-\(basePrivateShowing)")
     .transition(.opacity.combined(with:.scale(scale:0.99)))
     .animation(reduceMotion ? nil : .easeInOut(duration:0.35),value:hub.section)
    }
   }
   .onAppear { hub.compact = geo.size.width < 900; hub.width = geo.size.width }
   .onChange(of:geo.size.width) { _,width in hub.compact = width < 900; hub.width = width }
   .sheet(isPresented:$hub.jumpPresented) { hubJumpSheet }
   .onChange(of:hub.section) { _,_ in privatePad.close() }   // leaving her room hides it (stays unlocked)
   .onChange(of:live.running) { _,on in if on { privatePad.close() } }   // voice shares the screen: hide first
   .onChange(of:c.listening) { _,on in if on { privatePad.close() } }
  }
  .background(RedFront.bg)
  .preferredColorScheme(.dark)
 }

 // One soft red glow behind the middle, and a gentle dark edge. No hard bands.
 var redBackdrop: some View {
  ZStack {
   RedFront.bg
   RadialGradient(stops:[.init(color:HubTheme.hex(0x5A0D12),location:0),.init(color:HubTheme.hex(0x33080B),location:0.3),
                         .init(color:HubTheme.hex(0x170506),location:0.58),.init(color:RedFront.bg.opacity(0),location:1)],
                  center:UnitPoint(x:0.5,y:0.44),startRadius:0,endRadius:620)
   RadialGradient(colors:[.clear,.black.opacity(0.7)],center:UnitPoint(x:0.5,y:0.45),startRadius:420,endRadius:900)
   StarChartBackdrop().equatable().drawingGroup()   // never changes: drawn once, not every frame (full screen was slow, 2026-12-08)
  }
  .ignoresSafeArea()
  .accessibilityHidden(true)
 }

 // MARK: top bar

 var redTopBar: some View {
  HStack(spacing:hub.compact ? 6 : 10) {
   Button { privatePad.close(); hub.baseDeep = false; hubSelect(.home) } label: {
    HStack(alignment:.firstTextBaseline,spacing:8) {
     Text("H").font(.system(size:26,weight:.heavy)).foregroundStyle(RedFront.red)
     if !hub.compact { Text("THE HELM").font(.system(size:12,weight:.semibold)).tracking(5).foregroundStyle(RedFront.ink.opacity(0.85)) }
    }
    .frame(minHeight:34).contentShape(Rectangle())   // the gap between H and THE HELM clicks too
   }
   .buttonStyle(.plain).accessibilityLabel("The Helm Home").help("Home")
   .padding(.trailing,hub.compact ? 4 : 18)
   ScrollView(.horizontal,showsIndicators:false) {
    HStack(spacing:4) {
     ForEach(RedFront.tabs) { tab in redTab(tab) }
     if privatePad.config != nil { redKeyTab }
    }
   }
   Spacer(minLength:8)
   if hub.width > 1150 {
    TimelineView(.everyMinute) { t in
     Text(t.date,format:.dateTime.weekday(.abbreviated).month(.abbreviated).day().hour().minute())
      .font(.system(size:12.5,weight:.medium)).foregroundStyle(RedFront.sub)
    }
   }
   redBarButton("",icon:"magnifyingglass") { hub.jumpQuery = ""; hub.jumpPresented = true }
    .keyboardShortcut("k",modifiers:.command)
    .accessibilityLabel("Jump to a page").help("Every page, including the ones without a tab (Command-K)")
   redBarButton("",icon:"slider.horizontal.3") { c.showPanel = true }
    .keyboardShortcut(",",modifiers:.command)
    .accessibilityLabel("Settings").help("Settings (Command-comma)")
  }
  .padding(.horizontal,hub.compact ? 12 : 24).padding(.vertical,12)
  .background(LinearGradient(colors:[.black.opacity(0.5),.clear],startPoint:.top,endPoint:.bottom))
 }

 func redTab(_ tab: RedFront.Tab) -> some View {
  let group = hub.section == .meeting && meeting.tab == 7
  let on = !basePrivateShowing && (tab.id == "group" ? group : (RedFront.tabID(for:hub.section) == tab.id && !(tab.id == "chat" && group)))
  return Button { privatePad.close(); hub.baseDeep = false; hub.baseMore = ""; if tab.id == "chat" { meeting.tab = 6 }; if tab.id == "group" { meeting.tab = 7 }; withAnimation(reduceMotion ? nil : .spring(response:0.42,dampingFraction:0.82)) { hubSelect(tab.home) } } label: {
   Text(tab.name).font(.system(size:13.5,weight:on ? .semibold : .medium))
    .foregroundStyle(on ? Color.white : RedFront.ink.opacity(0.72))
    .padding(.horizontal,14).frame(minHeight:34)
    .background {
     if on {
      Capsule().fill(LinearGradient(colors:[RedFront.redHi,RedFront.redLo],startPoint:.top,endPoint:.bottom))
       .shadow(color:RedFront.red.opacity(0.35),radius:7)
       .matchedGeometryEffect(id:"redTabPill",in:redTabSpace)
     }
    }
    .contentShape(Capsule())
  }
  .buttonStyle(.plain)
  .keyboardShortcut(KeyEquivalent(tab.key),modifiers:.command)
  .accessibilityLabel(tab.name).accessibilityAddTraits(on ? .isSelected : [])
  .help("\(BaseUnit.pads.first { $0.id == tab.id }?.help ?? tab.name) (Command-\(tab.key))")
 }

 // The locked pad, as a tab: steel blue with a lock, never red.
 var redKeyTab: some View {
  let on = privatePad.open
  return Button { privatePad.tap(voiceOn:live.running || c.listening) } label: {
   HStack(spacing:6) {
    Image(systemName:privatePad.unlocked ? "lock.open.fill" : "lock.fill").font(.system(size:11,weight:.semibold))
    Text(privatePadLabel ?? "key").font(.system(size:13.5,weight:on ? .semibold : .medium))
   }
   .foregroundStyle(BaseUnit.keyInk)
   .padding(.horizontal,14).frame(minHeight:34)
   .background(Capsule().fill(on ? BaseUnit.key : BaseUnit.key.opacity(0.35)))
   .contentShape(Capsule())
  }
  .buttonStyle(.plain)
  .keyboardShortcut("7",modifiers:.command)
  .accessibilityLabel("Key, locked pad")
  .help("Locked. Opens with Touch ID or your Mac's password (Command-7)")
 }

 func redBarButton(_ title: String,icon: String,action: @escaping () -> Void) -> some View {
  Button(action:action) {
   HStack(spacing:7) {
    Image(systemName:icon).font(.system(size:12.5,weight:.semibold))
    if !title.isEmpty { Text(title).font(.system(size:12.5,weight:.medium)) }
   }
   .foregroundStyle(RedFront.ink.opacity(0.85))
   .padding(.horizontal,11).frame(minWidth:36,minHeight:34)
   .redGlass(10)
   .contentShape(RoundedRectangle(cornerRadius:10))
  }
  .buttonStyle(.plain)
 }

 // MARK: other rooms: the same real pages, inside one glass panel

 var redRoomPanel: some View {
  VStack(spacing:0) {
   if !privatePad.note.isEmpty && !basePrivateShowing {
    Text(privatePad.note).font(.system(size:12)).foregroundStyle(RedFront.warn).padding(.top,8)
   }
   baseSubTabs.padding(.top,10)
   Group {
    if basePrivateShowing { basePrivateRoom } else if baseShowsFront { baseFront } else { hubContent }
   }
   .frame(maxWidth:.infinity,maxHeight:.infinity)
  }
  .background(Color.black.opacity(0.35),in:RoundedRectangle(cornerRadius:22))
  .clipShape(RoundedRectangle(cornerRadius:22))
  .redGlass(22)
  .padding(.horizontal,hub.compact ? 12 : 24).padding(.bottom,hub.compact ? 12 : 22).padding(.top,2)
 }

 // MARK: home

 // Everything grows with the window (Matthew: full screen "not filled out right"): the side tiles take about a quarter of the
 // width each, the crew list shows what each one is doing once there's room, and "while you were away" shows more on a tall screen.
 var redSideWidth: CGFloat { min(max(hub.width * 0.25,260),460) }
 var redScale: CGFloat { min(max(hub.width / 1200,1),1.45) }

 var redHome: some View {
  GeometryReader { geo in
   let rows = max(4,min(14,Int((geo.size.height - 360) / 50)))
   let waits = redWaitItems
   let fits = rows <= 6 ? 1 : (rows <= 9 ? 2 : 3)                       // waiting cards that fit beside the robots tile
   let awayRows = max(2,rows - 2 - 3 * min(fits,waits.count))           // each card is about 3 away rows tall
   HStack(alignment:.top,spacing:hub.width > 1500 ? 28 : 20) {
    if !hub.compact {
     VStack(spacing:14) { redStatusTile.redAppear(0.05); redCrewTile(wide:redSideWidth >= 340).redAppear(0.12) }.frame(width:redSideWidth)
    }
    redCentre.frame(maxWidth:.infinity,maxHeight:.infinity).redAppear(0)
    if !hub.compact {
     VStack(spacing:14) { redWaitingTile(waits,fits:fits).redAppear(0.06); redRobotsTile.redAppear(0.1); redAwayTile(rows:awayRows,asks:Set(waits.compactMap { $0.message?.id })).redAppear(0.15) }.frame(width:redSideWidth)
    }
   }
   .frame(width:geo.size.width,height:geo.size.height)
  }
  .padding(.horizontal,hub.compact ? 12 : (hub.width > 1500 ? 36 : 24)).padding(.bottom,hub.compact ? 12 : 22).padding(.top,6)
  .onAppear {
   EcsLedgerModel.shared.load(); FridayDM.shared.start()
   // The Mac check runs by itself once per launch (read-only: FileVault, firewall, Gatekeeper, SIP, updates, startup items, apps online).
   if guardWatch.results.isEmpty && !guardWatch.checking { Task { await guardWatch.runChecks() } }
  }
  .onChange(of:meeting.threadAt) { _,_ in EcsLedgerModel.shared.reloadIfChanged() }   // prospect replies re-read with every room refresh
 }

 func redTileTitle(_ text: String) -> some View {
  Text(text.uppercased()).font(.system(size:10.5,weight:.medium)).tracking(1.5).foregroundStyle(RedFront.sub)
 }

 // MARK: centre: Friday

 var redCentre: some View {
  let dm = redDM
  let lastReply = dm.replies.last
  return VStack(spacing:0) {
   Spacer(minLength:0)
   // 20 frames a second is plenty for a 6-second breath; 30 made full screen lag (2026-12-08).
   TimelineView(.animation(minimumInterval:1.0/20.0,paused:reduceMotion)) { timeline in
    let now = timeline.date
    let state = orbState(at:now)
    let t = now.timeIntervalSinceReferenceDate
    // Slow breathing (about 6 s a breath) and two soft ripples drifting out. Quiet on purpose: Matthew, "the glow is a bit much".
    let breath = reduceMotion ? 0.5 : (sin(t * 2 * .pi / 6) + 1) / 2
    // The old red glow and ripple rings were removed (2026-12-08): the runic orb has its own glow and ring, and the old glow was
    // clipped flat at the top in full screen.
    ZStack {
     FridayOrb(state:state,t:t,level:orbLevel(at:now),size:hub.compact ? 150 : 210,animated:!reduceMotion,showsPicker:false)
      .scaleEffect((1 + 0.018 * breath) * (hub.compact ? 1 : redScale))
    }
    .frame(maxWidth:.infinity).frame(height:hub.compact ? 230 : 290 * redScale)   // the glow never sets the column's width
    .clipped()
    .accessibilityElement(children:.ignore).accessibilityLabel("Friday, \(deckStateWords(state))")
   }
   Text("Hey Matthew.")
    .font(.system(size:hub.compact ? 28 : 36 * redScale,weight:.bold))
    .foregroundStyle(LinearGradient(colors:[.white,HubTheme.hex(0xFFC9CB)],startPoint:.top,endPoint:.bottom))
    .padding(.top,8)
   Text(live.running ? "Friday's live and listening." : (c.listening ? "Friday's listening." : "Talk to Friday, or give her a job."))
    .font(.system(size:16)).foregroundStyle(RedFront.ink.opacity(0.72)).padding(.top,4)
   VStack(alignment:.leading,spacing:10) {
    if lastReply.map({ Date().timeIntervalSince($0.at) > 6 * 3600 }) ?? true {
     redBriefCard
    } else if let reply = lastReply {
     HStack(alignment:.firstTextBaseline,spacing:6) {
      Text("Friday:").font(.system(size:14,weight:.semibold)).foregroundStyle(HubTheme.hex(0xFF5A5F))
      Text(MeetingData.brief(reply.text,limit:220)).font(.system(size:14)).foregroundStyle(RedFront.ink).lineLimit(3).fixedSize(horizontal:false,vertical:true)
      Spacer(minLength:0)
     }
     .padding(.horizontal,16).padding(.vertical,12)
     .redGlass(16)
     Text(crewChatTime(reply.at) + " · private, only on this Mac").font(.system(size:11)).foregroundStyle(RedFront.sub).padding(.leading,4)
    }
    redAskBar
    redQuickJobsRow
    if !redDraft.draft.isEmpty && redSentNote.isEmpty {
     Text("Return sends it to Friday privately.").font(.system(size:11)).foregroundStyle(RedFront.sub).padding(.leading,18)
    } else if !redSentNote.isEmpty {
     Text(redSentNote).font(.system(size:11)).foregroundStyle(RedFront.good).padding(.leading,18)
    }
   }
   .frame(maxWidth:620 * redScale)
   .padding(.top,20)
   Spacer(minLength:0)
  }
 }

 var redSentNote: String {
  let dm = redDM
  guard let last = dm.sent.last else { return "" }
  if Set(dm.replies.map { $0.replyTo }).contains(last.id) { return "" }
  return Date().timeIntervalSince(last.at) < 600 ? "Sent. Friday is thinking…" : ""
 }

 // Typing sends a private message (the same inbox as the friday room). The red button is the one Talk button.
 var redAskBar: some View {
  let model = redDraft
  return HStack(spacing:10) {
   TextField("Say anything…",text:Binding(get:{ model.draft },set:{ model.draft = $0 }))
    .textFieldStyle(.plain).font(.system(size:15))
    .foregroundStyle(RedFront.ink)
    .onSubmit {
     let text = model.draft.trimmingCharacters(in:.whitespacesAndNewlines)
     guard !text.isEmpty else { return }
     if redDM.send(text) != nil { model.draft = "" }
    }
    .accessibilityLabel("Message Friday privately")
   Button { mainAction() } label: {
    Image(systemName:mainIcon).font(.system(size:16,weight:.bold)).foregroundStyle(.white)
     .frame(width:44,height:44)
     .background(Circle().fill(LinearGradient(colors:live.running || c.listening ? [RedFront.redLo,HubTheme.hex(0x7A0E12)] : [RedFront.redHi,RedFront.redLo],startPoint:.top,endPoint:.bottom)))
     .shadow(color:RedFront.red.opacity(0.5),radius:8)
   }
   .buttonStyle(.plain).disabled(DesignPreview.enabled)
   .accessibilityLabel(baseTalkWords)
   .help(c.tab == 0 ? (live.running ? "Stop the live session" : "Talk: shares your mic and screen with Google while it runs") : "Talk")
  }
  .padding(.leading,22).padding(.trailing,7).padding(.vertical,7)
  .background(Capsule().fill(LinearGradient(colors:[.black.opacity(0.65),HubTheme.hex(0x0A0203).opacity(0.65)],startPoint:.top,endPoint:.bottom)))
  .overlay(Capsule().stroke(RedFront.red.opacity(0.25),lineWidth:1))
 }

 // MARK: left: status + crew

 var redStatusTile: some View {
  let g = guardWatch
  let shield = GuardShield.summary(g.results)
  let runs = ventures.runs ?? []
  var newest: [String:AutomationRun] = [:]
  for run in runs where (newest[run.name]?.created ?? .distantPast) < (run.created ?? .distantPast) { newest[run.name] = run }
  let failing = newest.values.filter { $0.isFailing }.count
  return VStack(alignment:.leading,spacing:10) {
   HStack {
    redTileTitle("Status")
    Spacer()
    Button { hub.baseDeep = false; hubSelect(.shield) } label: { Text("Mac room →").font(.system(size:11,weight:.medium)).foregroundStyle(RedFront.red).hubHitArea(9,8) }
     .buttonStyle(.plain).help("Open the Mac room")
   }
   redStatusLine(g.locked ? RedFront.warn : (g.results.isEmpty ? RedFront.sub : (shield.verdict == .warn ? RedFront.warn : (shield.verdict == .ok ? RedFront.good : RedFront.sub))),
                 g.locked ? "Lockdown is on" : (g.results.isEmpty ? (g.checking ? "Checking your Mac…" : "Mac not checked yet") : (shield.verdict == .warn ? "Mac needs a look" : (shield.verdict == .ok ? "Mac safe" : "Mac: some checks couldn't be read"))))
   redStatusLine(ventures.runs == nil ? RedFront.sub : (failing == 0 ? RedFront.good : RedFront.warn),
                 ventures.runs == nil ? (ventures.failed ? "Daily jobs: couldn't reach GitHub" : "Daily jobs: loading…") : (failing == 0 ? "Daily jobs all passing" : "\(failing) daily job\(failing == 1 ? "" : "s") failing"))
   ForEach(redFailingRuns.prefix(3)) { run in redFailedJobRow(run) }
  }
  .onChange(of:(ventures.runs ?? []).map { $0.name + $0.status + $0.conclusion + $0.url }) { _,_ in redSyncFixer() }
  .frame(maxWidth:.infinity,alignment:.leading)
  .padding(16).redGlass()

 }

 func redStatusLine(_ color: Color,_ text: String) -> some View {
  HStack(spacing:9) {
   Circle().fill(color).frame(width:9,height:9).accessibilityHidden(true)
   Text(text).font(.system(size:14)).foregroundStyle(RedFront.ink).lineLimit(2)
  }
 }

 func redCrewTile(wide: Bool) -> some View {
  let crew = baseCrewFive
  return VStack(alignment:.leading,spacing:12) {
   redTileTitle("AI Crew")
   if wide {
    VStack(alignment:.leading,spacing:12) {
     ForEach(Array(crew.enumerated()),id:\.offset) { _,desk in
      let age = desk.at.map { Date().timeIntervalSince($0) }
      let here = age.map { $0 < CrewData.workingWindow } ?? false
      let today = age.map { $0 < 86400 } ?? false
      HStack(alignment:.top,spacing:12) {
       ZStack(alignment:.bottomTrailing) {
        Text(RedFront.crewLetter(desk.name)).font(.system(size:17,weight:.bold)).foregroundStyle(.white)
         .frame(width:42,height:42)
         .background(RoundedRectangle(cornerRadius:13).fill(LinearGradient(colors:[RedFront.crewColor(desk.name),RedFront.crewColor(desk.name).opacity(0.45)],startPoint:.topLeading,endPoint:.bottomTrailing)))
        Circle().fill(here ? HubTheme.green : (today ? HubTheme.sage : Color.gray)).frame(width:11,height:11)
         .overlay(Circle().stroke(HubTheme.hex(0x1A0B0C),lineWidth:3)).offset(x:3,y:3)
       }
       VStack(alignment:.leading,spacing:2) {
        HStack(spacing:6) {
         Text(desk.name).font(.system(size:13.5,weight:.semibold)).foregroundStyle(RedFront.ink)
         Text(here ? (desk.name == "Friday" ? "here" : "working") : (desk.at.map { CrewData.ago($0) } ?? "no post")).font(.system(size:11)).foregroundStyle(RedFront.sub)
        }
        Text(desk.what).font(.system(size:12)).foregroundStyle(RedFront.ink.opacity(0.75)).lineLimit(2).fixedSize(horizontal:false,vertical:true)
       }
       Spacer(minLength:0)
      }
      .saturation(today ? 1 : 0.15).opacity(today ? 1 : 0.6)
      .accessibilityElement(children:.combine)
     }
    }
   } else {
   LazyVGrid(columns:[GridItem(.flexible()),GridItem(.flexible())],spacing:14) {
     ForEach(Array(crew.enumerated()),id:\.offset) { _,desk in
      let age = desk.at.map { Date().timeIntervalSince($0) }
      let here = age.map { $0 < CrewData.workingWindow } ?? false
      let today = age.map { $0 < 86400 } ?? false
      let word = here ? (desk.name == "Friday" ? "here" : "working") : (desk.at.map { CrewData.ago($0) } ?? "no post")
      VStack(spacing:5) {
       ZStack(alignment:.bottomTrailing) {
        Text(RedFront.crewLetter(desk.name)).font(.system(size:19,weight:.bold)).foregroundStyle(.white)
         .frame(width:48,height:48)
         .background(RoundedRectangle(cornerRadius:15).fill(LinearGradient(colors:[RedFront.crewColor(desk.name),RedFront.crewColor(desk.name).opacity(0.45)],startPoint:.topLeading,endPoint:.bottomTrailing)))
        Circle().fill(here ? HubTheme.green : (today ? HubTheme.sage : Color.gray)).frame(width:12,height:12)
         .overlay(Circle().stroke(HubTheme.hex(0x1A0B0C),lineWidth:3)).offset(x:3,y:3)
       }
       Text(RedFront.crewShort(desk.name)).font(.system(size:12.5,weight:.medium)).foregroundStyle(RedFront.ink)
       Text(word).font(.system(size:10.5)).foregroundStyle(RedFront.sub).lineLimit(1)
      }
      .saturation(today ? 1 : 0.15).opacity(today ? 1 : 0.6)
      .accessibilityElement(children:.combine)
      .help(desk.what)
     }
    }
   }
   Spacer(minLength:0)
   Text(meeting.messages.isEmpty ? (meeting.loading ? "reading the crew's messages…" : "the crew's messages haven't loaded") : "from each one's newest post in the crew's messages")
    .font(.system(size:10.5)).foregroundStyle(RedFront.sub)
  }
  .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
  .padding(16).redGlass()
  .contentShape(RoundedRectangle(cornerRadius:22))
  .onTapGesture { hub.baseDeep = false; hubSelect(.jobs) }
 }

 // MARK: right: robots + while you were away

 // All the practice robots together: their account value against just holding the index with the same money.
 var redRobotsTile: some View {
  // Only robots with a real "just holding" number, benchmarked on the same index (crypto robots hold Bitcoin, so they're counted apart).
  let loaded = stocks.all.compactMap { $0 }
  let isCrypto: (StockRobot) -> Bool = { $0.benchmark.localizedCaseInsensitiveContains("bitcoin") || $0.benchmark.localizedCaseInsensitiveContains("btc") || $0.name.localizedCaseInsensitiveContains("crypto") }
  let robots = loaded.filter { $0.startCash > 0 && $0.spyValue > 0 && !isCrypto($0) }
  let leftOut = loaded.count - robots.count
  let start = robots.reduce(0) { $0 + $1.startCash }
  let value = robots.reduce(0) { $0 + $1.value }
  let hold = robots.reduce(0) { $0 + $1.spyValue }
  let pct = start > 0 ? (value - start) / start * 100 : 0
  let holdPct = start > 0 ? (hold - start) / start * 100 : 0
  // The OLDEST reading, so one stale robot can't hide behind a fresh time.
  let oldest = robots.compactMap { $0.updated }.min()
  let stale = oldest.map { Date().timeIntervalSince($0) > 86400 } ?? false
  func signed(_ p: Double) -> String { (p >= 0 ? "+" : "") + String(format:"%.1f%%",p) }
  return VStack(alignment:.leading,spacing:6) {
   redTileTitle("Robots · practice money · since start")
   if robots.isEmpty {
    Text(stocks.failed ? "Couldn't read the robots" : (stocks.loading ? "Reading the robots…" : "No robot readings yet")).font(.system(size:15,weight:.semibold)).foregroundStyle(RedFront.ink).padding(.vertical,6)
   } else {
    Text(signed(pct)).font(.system(size:32,weight:.bold)).foregroundStyle(pct >= 0 ? RedFront.good : HubTheme.hex(0xFF6A70))
    Text("just holding SPY \(signed(holdPct))").font(.system(size:13)).foregroundStyle(RedFront.ink.opacity(0.72))
    // One small bar per robot: up = ahead of just holding, down = behind.
    let gaps = robots.map { $0.vsHolding }
    let biggest = max(gaps.map { abs($0) }.max() ?? 1,1)
    HStack(alignment:.center,spacing:5) {
     ForEach(Array(robots.enumerated()),id:\.offset) { _,r in
      let h = CGFloat(abs(r.vsHolding) / biggest) * 18 + 2
      VStack(spacing:0) {
       Spacer(minLength:0)
       RoundedRectangle(cornerRadius:2).fill(r.vsHolding >= 0 ? RedFront.good : RedFront.red).frame(height:r.vsHolding >= 0 ? h : 0)
       Rectangle().fill(Color.white.opacity(0.15)).frame(height:1)
       RoundedRectangle(cornerRadius:2).fill(RedFront.red).frame(height:r.vsHolding < 0 ? h : 0)
       Spacer(minLength:0)
      }
      .frame(maxWidth:.infinity).frame(height:44)
      .help("\(r.name): \(StockHistory.signed(r.vsHolding)) vs just holding")
     }
    }
    .accessibilityElement(children:.ignore)
    .accessibilityLabel("\(robots.filter { $0.vsHolding >= 0 }.count) of \(robots.count) robots are ahead of just holding")
    Text("\(robots.count) stock robots · \(robots.filter { $0.vsHolding >= 0 }.count) ahead of holding" + (oldest.map { " · oldest reading \(crewChatTime($0))" } ?? "") + (leftOut > 0 ? " · \(leftOut) not counted (crypto or no benchmark)" : ""))
     .font(.system(size:10.5)).foregroundStyle(stale ? RedFront.warn : RedFront.sub).fixedSize(horizontal:false,vertical:true)
   }
   HStack(spacing:8) {
    Button { redDraft.draft = "Let's tune the robots. Which ones are behind just holding, and why?" } label: {
     Text("Tune with Friday →").font(.system(size:12,weight:.semibold)).foregroundStyle(.white)
      .padding(.horizontal,12).frame(minHeight:32)
      .background(Capsule().fill(LinearGradient(colors:[RedFront.redHi,RedFront.redLo],startPoint:.top,endPoint:.bottom)))
      .contentShape(Capsule())
    }
    .buttonStyle(.plain).help("Types a message to Friday in the box. It doesn't send until you press Return.")
    Button { hub.baseDeep = true; hubSelect(.stocks) } label: {
     Text("Open").font(.system(size:12,weight:.medium)).foregroundStyle(RedFront.ink).padding(.horizontal,12).frame(minHeight:32).redGlass(15)
      .contentShape(RoundedRectangle(cornerRadius:15))
    }
    .buttonStyle(.plain).help("Open the Robots room")
   }
   .padding(.top,4)
  }
  .frame(maxWidth:.infinity,alignment:.leading)
  .padding(16).redGlass()
 }

 // The crew's newest posts, each with who and when (their asks are in "Waiting on you" above).
 func redAwayTile(rows: Int,asks: Set<Int>) -> some View {
  let posts = Array(meeting.messages.filter { !asks.contains($0.id) }
                    .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }.prefix(rows))
  return VStack(alignment:.leading,spacing:4) {
   redTileTitle("While you were away").padding(.bottom,6)
   if posts.isEmpty {
    Text(meeting.threadFailed ? (GitHubRead.limitMessage() ?? "Couldn't reach the crew's messages.") : (meeting.loading ? "Reading…" : "Nothing new yet."))
     .font(.system(size:13)).foregroundStyle(RedFront.sub)
   }
   ForEach(posts) { m in redAwayRow(color:RedFront.crewColor(m.author.hasPrefix("Friday") ? "Friday" : (m.author.localizedCaseInsensitiveContains("New beginning") ? "New beginning" : (m.author.hasPrefix("Roxy") ? "Roxy" : (m.author.contains("NB2") ? "NB2" : "x")))),
                                    title:MeetingData.brief(m.text,limit:60),who:m.author,at:m.date) }
   Spacer(minLength:0)
   Button { hubHomeOpenRoom(6) } label: { Text("all messages →").font(.system(size:11.5,weight:.medium)).foregroundStyle(RedFront.red).hubHitArea(8,8) }
    .buttonStyle(.plain).help("Open the crew's messages")
  }
  .frame(maxWidth:.infinity,maxHeight:.infinity,alignment:.topLeading)
  .padding(16).redGlass()
 }

 func redAwayRow(color: Color,title: String,who: String,at: Date?) -> some View {
  HStack(alignment:.top,spacing:9) {
   RoundedRectangle(cornerRadius:3).fill(color).frame(width:8,height:8).padding(.top,5)
   VStack(alignment:.leading,spacing:1) {
    Text(title).font(.system(size:13)).foregroundStyle(RedFront.ink).lineLimit(2).fixedSize(horizontal:false,vertical:true)
    Text(who + (at.map { " · \(CrewData.ago($0))" } ?? "")).font(.system(size:10.5)).foregroundStyle(RedFront.sub).lineLimit(1)
   }
  }
  .padding(.vertical,4)
  .accessibilityElement(children:.combine)
 }
}

// MARK: fixing a failed daily job (red front, 2026-12-08: Matthew picked "fix buttons on problems")

// Why each failed daily job failed (the failing step, read from GitHub), and the Re-run button's state.
// Re-run asks GitHub to run the failed part of that run again, through Matthew's own `gh` login on this Mac (argument array, no shell).
// It only repeats a job he already runs every day; it never edits anything. A job that posts (ECS daily post) posts its normal daily card.
@MainActor final class RedJobFixer: ObservableObject {
 static let shared = RedJobFixer()
 @Published var why: [String:String] = [:]        // run id -> "failed at: <step>"
 @Published var state: [String:String] = [:]      // run id -> "re-running…" / "started" / error words
 private var asked: Set<String> = []

 // Jobs that post, publish or send. GitHub re-runs a whole job, not just the failed step, so a re-run could post the same thing twice
 // (review, 2026-12-08). These get "Ask Friday" only: she checks what already went out before trying again.
 static func posts(_ run: AutomationRun) -> Bool {
  let n = run.name.lowercased()
  return ["post","tweet","publish","pin","push","send","outreach","buffer","tiktok","instagram","facebook","story","reel"].contains { n.contains($0) }
 }

 static func runID(_ run: AutomationRun) -> String? {
  guard let id = run.url.split(separator:"/").last.map(String.init), Int(id) != nil else { return nil }
  return id
 }

 func explain(_ run: AutomationRun) {
  guard let id = Self.runID(run), !asked.contains(id) else { return }
  asked.insert(id)
  Task {
   guard let r = await GitHubRead.get("/actions/runs/\(id)/jobs",token:nil), r.status == 200,
         let json = try? JSONSerialization.jsonObject(with:r.body) as? [String:Any], let jobs = json["jobs"] as? [[String:Any]] else {
    why[id] = "couldn't read why from GitHub"; asked.remove(id); return
   }
   let steps = jobs.flatMap { ($0["steps"] as? [[String:Any]]) ?? [] }.filter { ($0["conclusion"] as? String) == "failure" }.compactMap { $0["name"] as? String }
   why[id] = steps.isEmpty ? "failed (no failing step named)" : "failed at: " + steps.joined(separator:", ")
  }
 }

 var canRerun: Bool { FileManager.default.isExecutableFile(atPath:GitHubRead.ghPath) }
 func busy(_ id: String) -> Bool { state[id].map { $0 == "re-running…" || $0.hasPrefix("started") } ?? false }

 // Called with the runs that are failing right now: a run that stopped failing loses its old words, so a new failure is read fresh.
 func forget(except failingIDs: Set<String>) {
  for id in Set(state.keys).union(why.keys).union(asked) where !failingIDs.contains(id) { state[id] = nil; why[id] = nil; asked.remove(id) }
 }
 // A re-run that failed again (GitHub says it's completed and failed again after we started it): read the new reason.
 // Only after GitHub showed the re-run actually running, so the old "failed" row read before it started doesn't count.
 private var sawRunning: Set<String> = []
 func sync(failing: Set<String>,running: Set<String>) {
  forget(except:failing.union(running))
  sawRunning.formUnion(running.filter { state[$0]?.hasPrefix("started") == true })
  for id in failing where sawRunning.contains(id) {
   sawRunning.remove(id); state[id] = "re-ran and failed again"; why[id] = nil; asked.remove(id)
  }
 }

 func rerun(_ run: AutomationRun,then refresh: @escaping () async -> Void) {
  guard let id = Self.runID(run), canRerun, !Self.posts(run), !busy(id) else { return }
  state[id] = "re-running…"
  let args = ["run","rerun",id,"--failed","-R","\(MeetingData.owner)/\(MeetingData.repo)"]
  Task.detached {
   let p = Process()
   p.executableURL = URL(fileURLWithPath:GitHubRead.ghPath)
   p.arguments = args
   p.standardInput = FileHandle.nullDevice
   p.standardOutput = FileHandle.nullDevice
   let err = Pipe()
   p.standardError = err
   var ok = false
   var words = ""
   do {
    try p.run()
    let data = err.fileHandleForReading.readDataToEndOfFile()
    p.waitUntilExit()
    ok = p.terminationStatus == 0
    words = String(data:data,encoding:.utf8)?.split(separator:"\n").first.map(String.init) ?? ""
   } catch { words = "couldn't start gh" }
   let done = ok, message = words
   await MainActor.run {
    self.state[id] = done ? "started on GitHub · checking back in a minute" : "didn't start: " + (message.isEmpty ? "GitHub said no" : String(message.prefix(80)))
   }
   if done {
    // Check back a few times: a refresh that's already running skips, and the re-run takes a while.
    for _ in 0..<4 { try? await Task.sleep(nanoseconds:60_000_000_000); await refresh() }
   }
  }
 }
}

extension CompanionInterfaceView {
 // The newest run of each daily job that failed, newest first.
 var redFailingRuns: [AutomationRun] {
  var newest: [String:AutomationRun] = [:]
  for run in ventures.runs ?? [] where (newest[run.name]?.created ?? .distantPast) < (run.created ?? .distantPast) { newest[run.name] = run }
  return newest.values.filter { $0.isFailing }.sorted { ($0.created ?? .distantPast) > ($1.created ?? .distantPast) }
 }

 // Keeps the fixer's words honest as the runs list changes (called when the list loads).
 func redSyncFixer() {
  guard let runs = ventures.runs else { return }
  var newest: [String:AutomationRun] = [:]
  for run in runs where (newest[run.name]?.created ?? .distantPast) < (run.created ?? .distantPast) { newest[run.name] = run }
  let failing = Set(newest.values.filter { $0.isFailing }.compactMap { RedJobFixer.runID($0) })
  let running = Set(newest.values.filter { $0.isRunning }.compactMap { RedJobFixer.runID($0) })
  redFixer.sync(failing:failing,running:running)
 }

 func redFailedJobRow(_ run: AutomationRun) -> some View {
  let fixer = redFixer
  let id = RedJobFixer.runID(run) ?? run.name
  return VStack(alignment:.leading,spacing:6) {
   Text(run.name).font(.system(size:13,weight:.semibold)).foregroundStyle(RedFront.ink)
   Text((fixer.why[id] ?? "reading why…") + (run.created.map { " · \(CrewData.ago($0))" } ?? ""))
    .font(.system(size:11)).foregroundStyle(RedFront.sub).fixedSize(horizontal:false,vertical:true)
   if let s = fixer.state[id] {
    Text(s).font(.system(size:11)).foregroundStyle(s.hasPrefix("didn't") ? RedFront.warn : RedFront.good).fixedSize(horizontal:false,vertical:true)
   }
   HStack(spacing:6) {
    if !RedJobFixer.posts(run) {
     redMiniButton("Re-run",primary:true) { fixer.rerun(run) { await ventures.refresh(force:true) } }
      .disabled(!fixer.canRerun || fixer.busy(id))
      .opacity(fixer.canRerun && !fixer.busy(id) ? 1 : 0.5)
      .help(fixer.canRerun ? "Runs this job again on GitHub, the same job it runs every day." : "Needs your gh login on this Mac (~/Claude/bin/gh)")
    }
    redMiniButton("Ask Friday",primary:RedJobFixer.posts(run)) {
     redFillDraft("The daily job \"\(run.name)\" failed (\(fixer.why[id] ?? "reason not read yet")). Run: \(run.url). Find out why and fix it, then tell me what you did." + (RedJobFixer.posts(run) ? " It's a posting job: check what already went out today before running anything again, so nothing posts twice." : ""))
    }
    .help(RedJobFixer.posts(run) ? "This job posts, so there's no Re-run button (a re-run could post twice). Friday checks what went out first. Types the job into her box; Return sends." : "Types the job into Friday's box. It doesn't send until you press Return.")
    redMiniButton("Open") { if let u = URL(string:run.url) { NSWorkspace.shared.open(u) } }
     .help("Opens the run on GitHub in your browser")
   }
  }
  .padding(10)
  .frame(maxWidth:.infinity,alignment:.leading)
  .background(RoundedRectangle(cornerRadius:12).fill(Color.white.opacity(0.04)))
  .overlay(RoundedRectangle(cornerRadius:12).stroke(RedFront.warn.opacity(0.25),lineWidth:1))
  .onAppear { fixer.explain(run) }
 }

 func redMiniButton(_ title: String,primary: Bool = false,_ action: @escaping () -> Void) -> some View {
  Button(action:action) {
   Text(title).font(.system(size:11.5,weight:.semibold)).foregroundStyle(primary ? Color.white : RedFront.ink)
    .padding(.horizontal,10).frame(minHeight:26)
    .background(Capsule().fill(primary ? AnyShapeStyle(LinearGradient(colors:[RedFront.redHi,RedFront.redLo],startPoint:.top,endPoint:.bottom)) : AnyShapeStyle(Color.white.opacity(0.08))))
    .hubHitArea(4,3)   // looks the same; clicks about 34 pt tall
  }
  .buttonStyle(.plain)
 }

 // MARK: quick jobs: one tap types a job into Friday's box (Return sends it). Built from what's really going on right now.

 var redQuickJobs: [(String,String)] {
  var jobs: [(String,String)] = []
  let failing = redFailingRuns
  if !failing.isEmpty {
   jobs.append(("Fix the failing jobs","These daily jobs are failing: \(failing.map { $0.name }.joined(separator:", ")). Find out why, fix what you can, and tell me what needs me."))
  }
  if !redWaitItems.isEmpty { jobs.append(("What needs me?","Go through what's waiting on me right now and tell me what each one needs, most important first.")) }
  let robots = stocks.all.compactMap { $0 }.filter { $0.spyValue > 0 }
  if robots.contains(where: { $0.vsHolding < 0 }) { jobs.append(("Tune the robots","Let's tune the practice robots. Which ones are behind just holding, why, and what one change would you test first?")) }
  jobs.append(("Plan my day","Here's my brief:\n" + redBriefLines.map { "- \($0.label): \($0.text)" }.joined(separator:"\n") + "\nPlan my day: what should I do first to get closer to the first paying client?"))
  return Array(jobs.prefix(4))
 }

 // Never wipes what he already typed: a job is added after it.
 func redFillDraft(_ text: String) {
  let now = redDraft.draft.trimmingCharacters(in:.whitespacesAndNewlines)
  redDraft.draft = now.isEmpty ? text : now + "\n\n" + text
 }

 var redQuickJobsRow: some View {
  HStack(spacing:8) {
   ForEach(Array(redQuickJobs.enumerated()),id:\.offset) { _,job in
    Button { redFillDraft(job.1) } label: {
     Text(job.0).font(.system(size:12,weight:.medium)).foregroundStyle(RedFront.ink.opacity(0.85))
      .padding(.horizontal,12).frame(minHeight:28)
      .background(Capsule().fill(Color.white.opacity(0.06)))
      .overlay(Capsule().stroke(RedFront.red.opacity(0.25),lineWidth:1))
      .hubHitArea(3,4)   // looks the same; clicks about 34 pt tall
    }
    .buttonStyle(.plain)
    .help("Types this into Friday's box: \"\(job.1)\" It doesn't send until you press Return.")
   }
  }
  .frame(maxWidth:.infinity)
 }
}

// MARK: waiting on you (red front, 2026-12-08: Matthew, "this is supposed to be my main hub and access point")

// Everything waiting on Matthew in one place: the crew's CONFIRM/URGENT asks from the room, and prospects whose newest reply
// (ecs/replies-log.csv in Helm-Private on this Mac) is a yes or a question from the last 7 days. Nothing goes to a prospect from here.
struct RedWaitItem: Identifiable {
 enum Kind { case urgent, reply, ask }
 let id: String
 let kind: Kind
 let title: String
 let who: String
 let at: Date?
 let message: RoomMessage?     // room asks only: what "Yes" answers
 let ask: String               // what "Ask Friday" adds to her box
}

@MainActor final class RedWaiting: ObservableObject {
 static let shared = RedWaiting()
 static let yesStart = "Yes, go ahead (re: "
 // id -> hidden until (seconds since 1970). "Not now" hides until 6 AM tomorrow; a yes he posted hides it for good (4 days > the 3-day window).
 @Published private(set) var hiddenUntil: [String:Double] = (UserDefaults.standard.dictionary(forKey:"red.waitHidden") as? [String:Double]) ?? [:]
 @Published var confirming: String?
 @Published var posting: String?
 @Published var note: [String:String] = [:]

 func hidden(_ id: String) -> Bool { (hiddenUntil[id] ?? 0) > Date().timeIntervalSince1970 }

 func hide(_ id: String,until: Date) {
  let now = Date().timeIntervalSince1970
  hiddenUntil = hiddenUntil.filter { $0.value > now }
  hiddenUntil[id] = until.timeIntervalSince1970
  UserDefaults.standard.set(hiddenUntil,forKey:"red.waitHidden")
  if confirming == id { confirming = nil }
 }

 static var tomorrowMorning: Date {
  var cal = Calendar.current
  cal.timeZone = TimeZone(identifier:"America/Moncton") ?? cal.timeZone
  let start = cal.startOfDay(for:Date().addingTimeInterval(86400))
  return cal.date(byAdding:.hour,value:6,to:start) ?? Date().addingTimeInterval(12 * 3600)
 }

 // The tag a yes is addressed to: a Local Claude chat keeps its name (its filter reads it), the rest use the posted tags.
 static func target(_ m: RoomMessage) -> String? {
  if MeetingData.lcName(m.author) != nil { return m.author }
  return MeetingData.canonical(m.author)
 }
 // The room composer's "to" for the asker (same picker indexes as the thread's Reply button).
 static func composeIndex(_ m: RoomMessage,meeting: MeetingHub) -> Int {
  switch MeetingData.canonical(m.author) {
  case "GPT"?: return 1
  case "Local Claude"?: return MeetingData.lcName(m.author).flatMap { meeting.lcTag($0) } ?? 3
  default: return 0
  }
 }

 static func body(_ m: RoomMessage) -> String { m.text.drop { $0 != ":" }.dropFirst().trimmingCharacters(in:.whitespacesAndNewlines) }
 static func yesWords(_ m: RoomMessage) -> String { yesStart + MeetingData.brief(body(m),limit:80) + ")" }

 // Posts his yes to the room, as him, addressed to whoever asked. Only after he pressed "Post yes" on the card.
 func sayYes(_ m: RoomMessage,id: String,meeting: MeetingHub) async {
  guard posting == nil else { return }
  guard meeting.hasToken, let token = meeting.savedToken() else { note[id] = "Room posting isn't connected on this Mac."; return }
  posting = id
  defer { posting = nil }
  guard let who = RedWaiting.target(m) else { note[id] = "Can't tell who asked, so there's no one to answer."; return }
  switch await MeetingData.post(RedWaiting.yesWords(m),from:"Matthew",to:who,token:token) {
  case .ok:
   note[id] = nil
   hide(id,until:Date().addingTimeInterval(4 * 86400))
   await meeting.refresh(force:true)
  case .failed(let reason):
   note[id] = "Didn't post: \(reason)"
   await meeting.refresh(force:true)   // if it landed anyway, the thread shows it and the card goes
  }
 }
}

extension CompanionInterfaceView {
 var redWaitItems: [RedWaitItem] {
  var items: [RedWaitItem] = []
  if !meeting.threadFailed {
   let cutoff = Date().addingTimeInterval(-3 * 86400)
   // His own posts answer what came before them, except yeses posted from this box (those answer one ask each).
   let mine = meeting.messages.filter { MeetingData.canonical($0.author) == "Matthew" }
   let lastMine = mine.filter { !$0.text.trimmingCharacters(in:.whitespaces).hasPrefix(RedWaiting.yesStart) }.compactMap { $0.date }.max() ?? .distantPast
   for m in meeting.messages {
    guard let date = m.date, date > cutoff, date > lastMine, !hub.dismissed.contains(m.id), deckIsAsk(m) else { continue }
    // Already answered from this box (on any Mac, or a post that landed even though GitHub timed out): his yes is in the thread.
    let yes = RedWaiting.yesWords(m)
    if mine.contains(where:{ ($0.date ?? .distantPast) >= date && $0.text.contains(yes) }) { continue }
    let id = "m\(m.id)"
    guard !redWaiting.hidden(id) else { continue }
    let urgent = m.text.trimmingCharacters(in:.whitespaces).uppercased().hasPrefix("URGENT")
    let body = RedWaiting.body(m)
    items.append(RedWaitItem(id:id,kind:urgent ? .urgent : .ask,title:MeetingData.brief(body,limit:140),who:MeetingData.display(MeetingData.canonical(m.author) ?? m.author),at:date,message:m,
                             ask:"\(m.author) is asking me: \"\(MeetingData.brief(body,limit:400))\". What do you think, and what happens if I say yes?"))
   }
  }
  // Prospects: the newest line for each business decides (a later "samples-sent" means it's handled).
  let weekAgo = Date().addingTimeInterval(-7 * 86400)
  for (name,rows) in Dictionary(grouping:Array(redLedger.ledger.replies.enumerated()),by:{ $0.element.name }) {
   guard let last = rows.max(by:{ (($0.element.at ?? .distantPast),$0.offset) < (($1.element.at ?? .distantPast),$1.offset) })?.element, let at = last.at, at > weekAgo,
         ["YES","QUESTION"].contains(last.kind.uppercased()) else { continue }
   let id = "r\(name)|\(Int(at.timeIntervalSince1970))"
   guard !redWaiting.hidden(id) else { continue }
   let what = EcsLedger.kindWords(last.kind)
   items.append(RedWaitItem(id:id,kind:.reply,title:"\(name) \(what)" + (last.summary.isEmpty ? "" : ": \(MeetingData.brief(last.summary,limit:100))"),who:"prospect reply",at:at,message:nil,
                            ask:"\(name) \(what) (logged \(crewChatTime(at))). Their note: \"\(last.summary)\". Help me answer them: draft a reply I can send, honest and short."))
  }
  let rank: (RedWaitItem.Kind) -> Int = { $0 == .urgent ? 0 : ($0 == .reply ? 1 : 2) }
  return items.sorted { rank($0.kind) != rank($1.kind) ? rank($0.kind) < rank($1.kind) : ($0.at ?? .distantPast) > ($1.at ?? .distantPast) }
 }

 func redWaitingTile(_ items: [RedWaitItem],fits: Int) -> some View {
  let roomUnknown = meeting.threadFailed || meeting.messages.isEmpty
  return VStack(alignment:.leading,spacing:8) {
   HStack {
    redTileTitle("Waiting on you")
    Spacer()
    if !items.isEmpty {
     Text("\(items.count)").font(.system(size:11,weight:.bold)).foregroundStyle(.white)
      .padding(.horizontal,7).padding(.vertical,2).background(RedFront.red,in:Capsule())
    }
   }
   if items.isEmpty {
    if roomUnknown {
     Text(meeting.threadFailed ? (GitHubRead.limitMessage() ?? "Can't see the crew's asks right now.") : "Checking what's waiting on you…")
      .font(.system(size:13)).foregroundStyle(RedFront.sub)
    } else {
     HStack(spacing:8) {
      Image(systemName:"checkmark.circle.fill").foregroundStyle(RedFront.good)
      Text("Nothing's waiting on you.").font(.system(size:13.5)).foregroundStyle(RedFront.ink)
     }
    }
   }
   ForEach(items.prefix(fits)) { item in redWaitCard(item).transition(.opacity.combined(with:.move(edge:.top))) }
   if items.count > fits {
    Button { hubHomeOpenRoom(6) } label: { Text("+ \(items.count - fits) more in the messages →").font(.system(size:11.5,weight:.medium)).foregroundStyle(RedFront.red).hubHitArea(8,8) }
     .buttonStyle(.plain)
   }
  }
  .animation(reduceMotion ? nil : .spring(response:0.4,dampingFraction:0.85),value:items.map { $0.id })
  .frame(maxWidth:.infinity,alignment:.leading)
  .padding(16).redGlass()
 }

 func redWaitCard(_ item: RedWaitItem) -> some View {
  let tint = item.kind == .urgent ? RedFront.red : (item.kind == .reply ? RedFront.good : RedFront.warn)
  let label = item.kind == .urgent ? "URGENT" : (item.kind == .reply ? "REPLY" : "YOUR OK?")
  let w = redWaiting
  return VStack(alignment:.leading,spacing:6) {
   HStack(spacing:6) {
    Text(label).font(.system(size:9,weight:.bold)).tracking(0.8).foregroundStyle(tint)
     .padding(.horizontal,5).padding(.vertical,2).background(tint.opacity(0.15),in:RoundedRectangle(cornerRadius:4))
    Text(item.who + (item.at.map { " · \(CrewData.ago($0))" } ?? "")).font(.system(size:10.5)).foregroundStyle(RedFront.sub).lineLimit(1)
   }
   Text(item.title).font(.system(size:13,weight:.semibold)).foregroundStyle(RedFront.ink).lineLimit(3).fixedSize(horizontal:false,vertical:true)
   if let m = item.message, w.confirming == item.id {
    Text("Posts \"\(RedWaiting.yesWords(m))\" in the room, as you, to \(item.who).").font(.system(size:11)).foregroundStyle(RedFront.sub)
     .fixedSize(horizontal:false,vertical:true)
    HStack(spacing:6) {
     redMiniButton(w.posting == item.id ? "Posting…" : "Post yes",primary:true) { Task { await w.sayYes(m,id:item.id,meeting:meeting) } }
      .disabled(w.posting != nil)
     redMiniButton("Cancel") { w.confirming = nil }
    }
   } else {
    HStack(spacing:6) {
     if let m = item.message, RedWaiting.target(m) != nil {
      redMiniButton("Yes",primary:true) {
       if meeting.hasToken { w.confirming = item.id }
       else {   // no posting key on this Mac: open the reply box to whoever asked, with the yes typed in; he presses Post
        hubHomeOpenRoom(5)
        meeting.compose(to:RedWaiting.composeIndex(m,meeting:meeting))
        meeting.draft = RedWaiting.yesWords(m)
       }
      }
      .help("Shows the exact words first; nothing posts until you press Post yes.")
     }
     redMiniButton("Ask Friday",primary:item.message.flatMap { RedWaiting.target($0) } == nil) { redFillDraft(item.ask) }
      .help("Puts this in Friday's box. Nothing sends until you press send.")
     redMiniButton("Not now") { w.hide(item.id,until:RedWaiting.tomorrowMorning) }
      .help("Hides it until 6 AM tomorrow.")
    }
   }
   if let n = w.note[item.id] { Text(n).font(.system(size:11)).foregroundStyle(RedFront.warn).fixedSize(horizontal:false,vertical:true) }
  }
  .padding(10).frame(maxWidth:.infinity,alignment:.leading)
  .background(tint.opacity(0.06),in:RoundedRectangle(cornerRadius:10))
  .overlay(alignment:.leading) { RoundedRectangle(cornerRadius:2).fill(tint).frame(width:3).padding(.vertical,8) }
  .overlay(RoundedRectangle(cornerRadius:10).stroke(tint.opacity(0.18),lineWidth:1))
 }
}

// MARK: morning brief (red front, 2026-12-08: Matthew picked the brief card after "Waiting on you")

// What happened since last night and what today holds, from what the Helm already reads: the crew's messages, the daily jobs
// (GitHub runs), the email send log and today's batch (Helm-Private, on this Mac), and the Waiting on you box. Shown in Friday's
// spot when her last reply is more than 6 hours old. Unknown stays "unknown"; nothing is guessed.
struct RedBriefLine: Identifiable { var id: String { label }; let label: String; let text: String; let color: Color }

extension CompanionInterfaceView {
 // "Since last night" = since 6 PM yesterday (Moncton) until 6 PM; after that, since 6 AM today.
 var redBriefSince: (start: Date,words: String) {
  var cal = Calendar(identifier:.gregorian)
  cal.timeZone = TimeZone(identifier:"America/Moncton") ?? .current
  let now = Date()
  let today = cal.startOfDay(for:now)
  if cal.component(.hour,from:now) >= 18 { return (cal.date(byAdding:.hour,value:6,to:today) ?? now,"Since this morning") }
  return (cal.date(byAdding:.hour,value:-6,to:today) ?? now,"Since last night")
 }

 var redBriefLines: [RedBriefLine] {
  let since = redBriefSince
  var lines: [RedBriefLine] = []
  // 1. The crew: how many posts, and the newest two in a few words.
  if meeting.threadFailed {
   lines.append(RedBriefLine(label:"Crew",text:"couldn't read the crew's messages",color:RedFront.sub))
  } else if meeting.messages.isEmpty {
   lines.append(RedBriefLine(label:"Crew",text:"reading the crew's messages…",color:RedFront.sub))
  } else {
   let posts = meeting.messages.filter { ($0.date ?? .distantPast) > since.start && MeetingData.canonical($0.author) != "Matthew" }
                               .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }
   let top = posts.prefix(2).map { m -> String in
    let first = m.text.components(separatedBy:"\n").first ?? m.text
    return MeetingData.brief(first,limit:44) + " (" + MeetingData.display(MeetingData.canonical(m.author) ?? m.author) + ")"
   }
   lines.append(RedBriefLine(label:"Crew",text:posts.isEmpty ? "quiet, no new posts" : "\(posts.count) post\(posts.count == 1 ? "" : "s"): " + top.joined(separator:"; "),
                             color:posts.isEmpty ? RedFront.sub : RedFront.crewColor("New beginning")))
  }
  // 2. Daily jobs: how many ran in the window, and what is still failing.
  if let runs = ventures.runs {
   let done = Set(runs.filter { ($0.created ?? .distantPast) > since.start && $0.status == "completed" }.map { $0.name }).count
   let failing = redFailingRuns.map { $0.name }
   let text = (done == 0 ? "none finished yet" : "\(done) ran") + (failing.isEmpty ? ", all passing" : ", \(failing.count) failing (\(failing.prefix(2).joined(separator:", ")))")
   lines.append(RedBriefLine(label:"Jobs",text:text,color:failing.isEmpty ? RedFront.good : RedFront.warn))
  } else {
   lines.append(RedBriefLine(label:"Jobs",text:ventures.failed ? "couldn't reach GitHub" : "loading…",color:RedFront.sub))
  }
  // 3. Selling: today's batch, the last send, and replies this week.
  let l = redLedger.ledger
  if l.readAt == nil {
   lines.append(RedBriefLine(label:"Emails",text:"reading the send log…",color:RedFront.sub))
  } else if l.emailed == nil {
   lines.append(RedBriefLine(label:"Emails",text:"couldn't read the send log on this Mac",color:RedFront.sub))
  } else {
   var parts: [String] = []
   if let ready = l.todayReady { parts.append(l.todaySent >= ready && ready > 0 ? "today's batch sent (\(l.todaySent))" : "today's batch: \(ready) to send" + (l.todaySent > 0 ? ", \(l.todaySent) sent" : "")) }
   else { parts.append("no batch for today") }
   if let last = l.lastSendAt, l.todaySent == 0 { parts.append("last sent \(crewChatTime(last)) (\(l.lastSendCount))") }
   let week = l.replies.filter { ($0.at ?? .distantPast) > Date().addingTimeInterval(-7 * 86400) && $0.kind.lowercased() != "spam-report" }.count
   parts.append(week == 0 ? "no replies this week" : "\(week) repl\(week == 1 ? "y" : "ies") this week")
   lines.append(RedBriefLine(label:"Emails",text:parts.joined(separator:" · "),color:l.todayReady != nil ? RedFront.warn : RedFront.sub))
  }
  // 4. Waiting on you.
  let waiting = redWaitItems.count
  if !(meeting.threadFailed || meeting.messages.isEmpty) || waiting > 0 {
   lines.append(RedBriefLine(label:"You",text:waiting == 0 ? "nothing waiting on you" : "\(waiting) thing\(waiting == 1 ? "" : "s") waiting on you",
                             color:waiting == 0 ? RedFront.good : RedFront.red))
  }
  return lines
 }

 var redBriefCard: some View {
  let since = redBriefSince
  return VStack(alignment:.leading,spacing:9) {
   HStack(spacing:6) {
    Text("Friday's brief").font(.system(size:13,weight:.semibold)).foregroundStyle(HubTheme.hex(0xFF5A5F))
    Text("· \(since.words.lowercased()) · from your Helm").font(.system(size:11)).foregroundStyle(RedFront.sub)
    Spacer(minLength:0)
   }
   ForEach(redBriefLines) { line in
    HStack(alignment:.top,spacing:8) {
     Circle().fill(line.color).frame(width:7,height:7).padding(.top,5).accessibilityHidden(true)
     Text(line.label).font(.system(size:12.5,weight:.semibold)).foregroundStyle(RedFront.ink).frame(width:50,alignment:.leading)
     Text(line.text).font(.system(size:13)).foregroundStyle(RedFront.ink.opacity(0.88)).lineLimit(2).fixedSize(horizontal:false,vertical:true)
     Spacer(minLength:0)
    }
    .accessibilityElement(children:.combine)
   }
  }
  .padding(.horizontal,16).padding(.vertical,13)
  .redGlass(16)
 }
}

// A faint star chart behind everything (Matthew, 2026-12-08: "make the backgrounds look cool too"; look from his Gemini board):
// giant astrolabe circles around Friday's spot, spokes and a few long diagonals with small nodes, and scattered stars.
// Drawn still (no clock), so it costs nothing per frame.
struct StarChartBackdrop: View, Equatable {
 static func == (a: StarChartBackdrop,b: StarChartBackdrop) -> Bool { true }
 static let stars: [(x: Double,y: Double,s: Double)] = (0..<160).map { i in
  let k = Double(i)
  return (x: abs(sin(k * 12.9898 + 1.3)),y: abs(sin(k * 78.233 + 0.7)),s: 0.5 + abs(sin(k * 3.17)) * 1.1)
 }
 var body: some View {
  Canvas { ctx,box in
   let c = CGPoint(x:box.width * 0.5,y:box.height * 0.44)
   let rose = Color(red:0.93,green:0.58,blue:0.55)
   let unit = max(box.width,box.height)
   func ring(_ r: Double,_ a: Double,_ w: Double = 0.8) {
    ctx.stroke(Path(ellipseIn:CGRect(x:c.x - r,y:c.y - r,width:r * 2,height:r * 2)),with:.color(rose.opacity(a)),lineWidth:w)
   }
   func line(_ p: CGPoint,_ q: CGPoint,_ a: Double,dashed: Bool = false) {
    var path = Path(); path.move(to:p); path.addLine(to:q)
    ctx.stroke(path,with:.color(rose.opacity(a)),style:StrokeStyle(lineWidth:0.7,dash:dashed ? [4,7] : []))
   }
   // giant astrolabe circles
   let radii: [Double] = [0.22,0.34,0.47,0.62,0.80]
   for (i,r) in radii.enumerated() { ring(unit * r,i % 2 == 0 ? 0.16 : 0.11) }
   // spokes every 30 degrees, from the second circle out
   for k in 0..<12 {
    let a = Double(k) / 12 * 2 * .pi
    let p = CGPoint(x:c.x + cos(a) * unit * 0.34,y:c.y + sin(a) * unit * 0.34)
    let q = CGPoint(x:c.x + cos(a) * unit * 0.95,y:c.y + sin(a) * unit * 0.95)
    line(p,q,k % 3 == 0 ? 0.13 : 0.08,dashed:k % 3 != 0)
   }
   // long diagonals across the chart, like the board's
   line(CGPoint(x:0,y:box.height * 0.18),CGPoint(x:box.width,y:box.height * 0.82),0.09,dashed:true)
   line(CGPoint(x:0,y:box.height * 0.82),CGPoint(x:box.width,y:box.height * 0.18),0.09,dashed:true)
   line(CGPoint(x:0,y:c.y),CGPoint(x:box.width,y:c.y),0.08)
   // small nodes where spokes meet circles
   for (i,r) in radii.enumerated() where i > 0 {
    for k in stride(from:(i % 2),to:12,by:3) {
     let a = Double(k) / 12 * 2 * .pi
     let p = CGPoint(x:c.x + cos(a) * unit * r,y:c.y + sin(a) * unit * r)
     ctx.fill(Path(ellipseIn:CGRect(x:p.x - 3,y:p.y - 3,width:6,height:6)),with:.color(rose.opacity(0.28)))
    }
   }
   // scattered stars
   for s in StarChartBackdrop.stars {
    let p = CGPoint(x:s.x * box.width,y:s.y * box.height)
    ctx.fill(Path(ellipseIn:CGRect(x:p.x - s.s / 2,y:p.y - s.s / 2,width:s.s,height:s.s)),with:.color(Color.white.opacity(0.22 + 0.25 * (s.s - 0.5))))
   }
  }
  .allowsHitTesting(false)
  .accessibilityHidden(true)
 }
}
