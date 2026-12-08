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
 ]

 // Each crew desk gets its own colour and letter, the same every time.
 // Pages Matthew doesn't use, cleared from the red look (2026-12-08: "clear useless tabs"). Hidden, not deleted: the base unit still
 // has every one, and "Base unit" in the top bar brings them back.
 static let hidden: Set<HubSection> = [.game,.stream,.lab,.realFake,.council,.hacking,.crewStation]
 static func shows(_ section: HubSection) -> Bool { !BaseUnit.red || !hidden.contains(section) }

 static func tabID(for section: HubSection) -> String? { section == .stocks ? "robots" : BaseUnit.pad(for:section)?.id }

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
   .onChange(of:hub.section) { _,_ in privatePad.lock() }   // leaving her room locks it again
   .onChange(of:live.running) { _,on in if on { privatePad.lock() } }   // voice shares the screen: lock first
   .onChange(of:c.listening) { _,on in if on { privatePad.lock() } }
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
  }
  .ignoresSafeArea()
  .accessibilityHidden(true)
 }

 // MARK: top bar

 var redTopBar: some View {
  HStack(spacing:hub.compact ? 6 : 10) {
   Button { privatePad.lock(); hub.baseDeep = false; hubSelect(.home) } label: {
    HStack(alignment:.firstTextBaseline,spacing:8) {
     Text("H").font(.system(size:26,weight:.heavy)).foregroundStyle(RedFront.red)
     if !hub.compact { Text("THE HELM").font(.system(size:12,weight:.semibold)).tracking(5).foregroundStyle(RedFront.ink.opacity(0.85)) }
    }
   }
   .buttonStyle(.plain).accessibilityLabel("The Helm Home")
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
   redBarButton(hub.width > 1150 ? "Base unit" : "",icon:"arrow.uturn.backward") { hub.redFront = false }
    .accessibilityLabel("Switch to the base unit look").help("Go back to the base unit (pads) look. Switch back from its top bar.")
  }
  .padding(.horizontal,hub.compact ? 12 : 24).padding(.vertical,12)
  .background(LinearGradient(colors:[.black.opacity(0.5),.clear],startPoint:.top,endPoint:.bottom))
 }

 func redTab(_ tab: RedFront.Tab) -> some View {
  let on = !basePrivateShowing && RedFront.tabID(for:hub.section) == tab.id
  return Button { privatePad.lock(); hub.baseDeep = false; hub.baseMore = ""; withAnimation(reduceMotion ? nil : .spring(response:0.42,dampingFraction:0.82)) { hubSelect(tab.home) } } label: {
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
   HStack(alignment:.top,spacing:hub.width > 1500 ? 28 : 20) {
    if !hub.compact {
     VStack(spacing:14) { redStatusTile.redAppear(0.05); redCrewTile(wide:redSideWidth >= 340).redAppear(0.12) }.frame(width:redSideWidth)
    }
    redCentre.frame(maxWidth:.infinity,maxHeight:.infinity).redAppear(0)
    if !hub.compact {
     VStack(spacing:14) { redRobotsTile.redAppear(0.08); redAwayTile(rows:rows).redAppear(0.15) }.frame(width:redSideWidth)
    }
   }
   .frame(width:geo.size.width,height:geo.size.height)
  }
  .padding(.horizontal,hub.compact ? 12 : (hub.width > 1500 ? 36 : 24)).padding(.bottom,hub.compact ? 12 : 22).padding(.top,6)
  .onAppear { EcsLedgerModel.shared.load(); FridayDM.shared.start() }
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
   TimelineView(.animation(minimumInterval:1.0/30.0,paused:reduceMotion)) { timeline in
    let now = timeline.date
    let state = orbState(at:now)
    let t = now.timeIntervalSinceReferenceDate
    // Slow breathing (about 6 s a breath) and two soft ripples drifting out. Quiet on purpose: Matthew, "the glow is a bit much".
    let breath = reduceMotion ? 0.5 : (sin(t * 2 * .pi / 6) + 1) / 2
    ZStack {
     Circle().fill(RadialGradient(colors:[RedFront.red.opacity(0.10 + 0.05 * breath),RedFront.red.opacity(0.03),.clear],center:.center,startRadius:30,endRadius:170))
      .frame(width:340,height:340).frame(width:0,height:0)
     if !reduceMotion {
      ForEach(0..<2,id:\.self) { i in
       let phase = (t / 7 + Double(i) / 2).truncatingRemainder(dividingBy:1)
       Circle().stroke(RedFront.red.opacity(0.22 * (1 - phase)),lineWidth:1)
        .frame(width:170 + 120 * phase,height:170 + 120 * phase).frame(width:0,height:0)
      }
     } else {
      Circle().stroke(RedFront.red.opacity(0.18),lineWidth:1).frame(width:182,height:182)
     }
     FridayOrb(state:state,t:t,level:orbLevel(at:now),size:hub.compact ? 104 : 136,animated:!reduceMotion,showsPicker:false)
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
    if let reply = lastReply {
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
  let needs: Int? = (meeting.threadFailed || meeting.messages.isEmpty) ? nil : deckOkCards.count
  return VStack(alignment:.leading,spacing:10) {
   redTileTitle("Status")
   redStatusLine(g.locked ? RedFront.warn : (g.results.isEmpty ? RedFront.sub : (shield.verdict == .warn ? RedFront.warn : (shield.verdict == .ok ? RedFront.good : RedFront.sub))),
                 g.locked ? "Lockdown is on" : (g.results.isEmpty ? "Mac not checked yet" : (shield.verdict == .warn ? "Mac needs a look" : (shield.verdict == .ok ? "Mac safe" : "Mac: some checks couldn't be read"))))
   redStatusLine(ventures.runs == nil ? RedFront.sub : (failing == 0 ? RedFront.good : RedFront.warn),
                 ventures.runs == nil ? (ventures.failed ? "Daily jobs: couldn't reach GitHub" : "Daily jobs: loading…") : (failing == 0 ? "Daily jobs all passing" : "\(failing) daily job\(failing == 1 ? "" : "s") failing"))
   redStatusLine(needs == nil ? RedFront.sub : (needs == 0 ? RedFront.good : RedFront.red),
                 needs == nil ? (meeting.threadFailed ? "Can't see what needs you" : "Checking what needs you…") : (needs == 0 ? "Nothing needs you" : "\(needs!) thing\(needs == 1 ? " needs" : "s need") you"))
  }
  .frame(maxWidth:.infinity,alignment:.leading)
  .padding(16).redGlass()
  .contentShape(RoundedRectangle(cornerRadius:22))
  .onTapGesture { hub.baseDeep = false; hubSelect(.shield) }
  .help("Open the Mac room")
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
      .padding(.horizontal,12).frame(minHeight:30)
      .background(Capsule().fill(LinearGradient(colors:[RedFront.redHi,RedFront.redLo],startPoint:.top,endPoint:.bottom)))
    }
    .buttonStyle(.plain).help("Types a message to Friday in the box. It doesn't send until you press Return.")
    Button { hub.baseDeep = true; hubSelect(.stocks) } label: {
     Text("Open").font(.system(size:12,weight:.medium)).foregroundStyle(RedFront.ink).padding(.horizontal,12).frame(minHeight:30).redGlass(15)
    }
    .buttonStyle(.plain)
   }
   .padding(.top,4)
  }
  .frame(maxWidth:.infinity,alignment:.leading)
  .padding(16).redGlass()
 }

 // What needs him first, then the crew's newest posts, each with where and when.
 func redAwayTile(rows: Int) -> some View {
  let needs = meeting.threadFailed ? [] : Array(deckOkCards.prefix(3))
  let posts = Array(meeting.messages.filter { m in !needs.contains { $0.id == m.id } }
                    .sorted { ($0.date ?? .distantPast) > ($1.date ?? .distantPast) }.prefix(max(0,rows - needs.count)))
  return VStack(alignment:.leading,spacing:4) {
   redTileTitle("While you were away").padding(.bottom,6)
   if needs.isEmpty && posts.isEmpty {
    Text(meeting.threadFailed ? (GitHubRead.limitMessage() ?? "Couldn't reach the crew's messages.") : (meeting.loading ? "Reading…" : "Nothing new yet."))
     .font(.system(size:13)).foregroundStyle(RedFront.sub)
   }
   ForEach(needs) { m in redAwayRow(color:RedFront.red,title:MeetingData.brief(m.text.drop { $0 != ":" }.dropFirst().trimmingCharacters(in:.whitespacesAndNewlines),limit:60),who:m.author,at:m.date) }
   ForEach(posts) { m in redAwayRow(color:RedFront.crewColor(m.author.hasPrefix("Friday") ? "Friday" : (m.author.localizedCaseInsensitiveContains("New beginning") ? "New beginning" : (m.author.hasPrefix("Roxy") ? "Roxy" : (m.author.contains("NB2") ? "NB2" : "x")))),
                                    title:MeetingData.brief(m.text,limit:60),who:m.author,at:m.date) }
   Spacer(minLength:0)
   Button { hubHomeOpenRoom(6) } label: { Text("all messages →").font(.system(size:11.5,weight:.medium)).foregroundStyle(RedFront.red) }
    .buttonStyle(.plain)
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
