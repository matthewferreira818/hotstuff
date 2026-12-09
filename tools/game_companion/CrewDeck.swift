import SwiftUI

// The Crew Deck (Friday, 2026-12-09, Matthew: "we need a better crew deck, way better"). A pixel office plus one card per crew member.
// This public code names nobody: the roster (names, ranks, jobs, experiments) is read from ~/Claude/friday-private/crew-roster.json.
// Without that file it shows a placeholder. What a character does in the office is only what real signals say (the live crew data
// passed in, or a private folder that changed recently); nothing is invented. ALL art is our own, drawn from plain rectangles.
// Self-contained on purpose (SwiftUI only), so it can be rendered to a picture on its own for checking.

enum DeckState: String { case working, idle, away, failing, unknown }

struct DeckEntry: Codable, Identifiable {
 var id: String
 var name: String
 var title: String
 var rank: Int                 // 0 boss · 1 right hand · 2 crew · 3 trainee
 var jobs: [String]
 var experiment: String
 var score: String
 var kept: Int
 var tossed: Int
 var look: String
 var match: [String]
 var watch: String?            // a folder under friday-private: changed in the last 30 min = working
}

struct DeckRoster: Codable {
 var crew: [DeckEntry]
 static var fileURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private/crew-roster.json") }
 static func load() -> DeckRoster? {
  guard let data = try? Data(contentsOf:fileURL) else { return nil }
  return try? JSONDecoder().decode(DeckRoster.self,from:data)
 }
 static let placeholder = DeckRoster(crew:[
  DeckEntry(id:"boss",name:"Boss",title:"The Boss",rank:0,jobs:["Add crew-roster.json in the private folder to fill this deck."],experiment:"",score:"",kept:0,tossed:0,look:"boss",match:[],watch:nil),
 ])
}

// One live line per crew member, worked out by the caller from the app's real signals.
struct DeckLive { var state: DeckState; var detail: String }

struct DeckMember: Identifiable {
 var entry: DeckEntry
 var live: DeckLive
 var id: String { entry.id }
}

enum CrewDeck {
 // Newest change inside a private folder, for the "watch" signal.
 static func newestChange(_ folder: String) -> Date? {
  let base = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private",isDirectory:true).appendingPathComponent(folder,isDirectory:true)
  guard let items = try? FileManager.default.contentsOfDirectory(at:base,includingPropertiesForKeys:[.contentModificationDateKey],options:[.skipsHiddenFiles]) else { return nil }
  return items.compactMap { try? $0.resourceValues(forKeys:[.contentModificationDateKey]).contentModificationDate }.max()
 }

 static func ago(_ d: Date,now: Date = Date()) -> String {
  let s = max(0,Int(now.timeIntervalSince(d)))
  if s < 90 { return "just now" }
  if s < 3600 { return "\(s / 60) min ago" }
  if s < 86400 { return "\(s / 3600) h ago" }
  return "\(s / 86400) d ago"
 }

 // Joins the roster with live signals: `lookup` answers for a match word (from the app's crew data).
 static func members(roster: DeckRoster,lookup: (String) -> DeckLive?,now: Date = Date()) -> [DeckMember] {
  roster.crew.sorted { ($0.rank,0) < ($1.rank,0) }.map { e in
   if e.rank == 0 { return DeckMember(entry:e,live:DeckLive(state:.idle,detail:"Off duty. The crew reports to him.")) }
   for word in e.match { if let l = lookup(word) { return DeckMember(entry:e,live:l) } }
   if let w = e.watch, let d = newestChange(w) {
    let fresh = now.timeIntervalSince(d) < 30 * 60
    return DeckMember(entry:e,live:DeckLive(state:fresh ? .working : .idle,detail:fresh ? "Working: files changed \(ago(d,now:now))." : "Resting. Last work \(ago(d,now:now))."))
   }
   return DeckMember(entry:e,live:DeckLive(state:.unknown,detail:"No signal yet."))
  }
 }

 static func hex(_ v: UInt32,_ a: Double = 1) -> Color { Color(red:Double((v >> 16) & 0xFF) / 255,green:Double((v >> 8) & 0xFF) / 255,blue:Double(v & 0xFF) / 255,opacity:a) }
 static let ink = hex(0xECEDEF), dim = hex(0x9A9CA3), card = hex(0x111114), line = Color.white.opacity(0.07)
 static func color(_ s: DeckState) -> Color {
  switch s { case .working: return hex(0x34D399); case .idle: return hex(0x8B8FA3); case .away: return hex(0xF5B84A); case .failing: return hex(0xF0605D); case .unknown: return hex(0x5B5E68) }
 }
 static func word(_ s: DeckState) -> String {
  switch s { case .working: return "working"; case .idle: return "resting"; case .away: return "away"; case .failing: return "needs help"; case .unknown: return "no signal" }
 }
 static func rankWord(_ r: Int) -> String { ["BOSS","RIGHT HAND","CREW","TRAINEE"][min(max(r,0),3)] }

 // Each look: hair, skin, shirt, trousers, accent.
 static func palette(_ look: String) -> (hair: Color,skin: Color,shirt: Color,legs: Color,accent: Color) {
  switch look {
  case "boss":    return (hex(0x2B1D14),hex(0xE7B98F),hex(0x1E2A44),hex(0x1A1A20),hex(0xE9C46A))
  case "friday":  return (hex(0xB3542E),hex(0xF0C8A0),hex(0x0E7C6B),hex(0x22262E),hex(0x5FD3C6))
  case "cloud":   return (hex(0xDADDE3),hex(0xE9C3A1),hex(0x4361EE),hex(0x23263A),hex(0x9DB4FF))
  case "watcher": return (hex(0x111111),hex(0xC99572),hex(0x5A3E8C),hex(0x1F1C26),hex(0xB79CFF))
  case "rose":  return (hex(0x6B3A23),hex(0xF2CFB0),hex(0xC2557A),hex(0x2A2030),hex(0xFF9CC2))
  case "mint":   return (hex(0xE2C16B),hex(0xEFCBA9),hex(0x2E8B57),hex(0x1E2A24),hex(0x8EF0B4))
  default:        return (hex(0x444444),hex(0xE0B894),hex(0x666A75),hex(0x2A2A2A),hex(0xAAAAAA))
  }
 }
}

// MARK: - The whole deck

struct CrewDeckView: View {
 let members: [DeckMember]
 var reduceMotion = false
 var openMeeting: () -> Void = {}

 var body: some View {
  VStack(alignment:.leading,spacing:12) {
   header
   CrewOfficeView(members:members,reduceMotion:reduceMotion)
    .aspectRatio(CrewOfficeView.logical.width / CrewOfficeView.logical.height,contentMode:.fit)
    .frame(maxWidth:.infinity)
    .clipShape(RoundedRectangle(cornerRadius:10))
    .overlay(RoundedRectangle(cornerRadius:10).stroke(CrewDeck.line,lineWidth:1))
   chain
   LazyVGrid(columns:[GridItem(.adaptive(minimum:250),spacing:12,alignment:.top)],alignment:.leading,spacing:12) {
    ForEach(members.filter { $0.entry.rank > 0 }) { m in CrewDeckCard(member:m,openMeeting:openMeeting) }
   }
  }
 }

 var header: some View {
  let crew = members.filter { $0.entry.rank > 0 }
  return HStack(alignment:.firstTextBaseline,spacing:10) {
   Text("Crew Deck").font(.system(size:20,weight:.bold,design:.rounded)).foregroundStyle(CrewDeck.ink)
   Text("\(crew.filter { $0.live.state == .working }.count) working · \(crew.filter { $0.live.state == .idle }.count) resting · \(crew.filter { $0.live.state == .unknown }.count) no signal")
    .font(.system(size:12,design:.rounded)).foregroundStyle(CrewDeck.dim)
   Spacer(minLength:0)
   Text("Moving up = work ethic + loyalty").font(.system(size:11.5,weight:.semibold,design:.rounded)).foregroundStyle(CrewDeck.hex(0xE9C46A))
    .padding(.horizontal,9).padding(.vertical,4).background(Capsule().fill(CrewDeck.hex(0xE9C46A,0.12)))
  }
 }

 // Chain of command, one line: Boss → Right hand → crew → trainees.
 var chain: some View {
  let tiers = (0...3).map { r in members.filter { $0.entry.rank == r } }.filter { !$0.isEmpty }
  return ViewThatFits(in:.horizontal) {
   HStack(spacing:8) { chainItems(tiers) }
   VStack(alignment:.leading,spacing:6) { chainItems(tiers) }
  }
  .padding(10).frame(maxWidth:.infinity,alignment:.leading)
  .background(RoundedRectangle(cornerRadius:10).fill(CrewDeck.card))
  .overlay(RoundedRectangle(cornerRadius:10).stroke(CrewDeck.line,lineWidth:1))
  .accessibilityElement(children:.combine)
 }

 @ViewBuilder func chainItems(_ tiers: [[DeckMember]]) -> some View {
  ForEach(Array(tiers.enumerated()),id:\.offset) { i,tier in
   if i > 0 { Image(systemName:"chevron.right").font(.system(size:10,weight:.bold)).foregroundStyle(CrewDeck.dim) }
   VStack(alignment:.leading,spacing:2) {
    Text(CrewDeck.rankWord(tier[0].entry.rank)).font(.system(size:9,weight:.heavy,design:.rounded)).foregroundStyle(CrewDeck.dim).tracking(0.8)
    HStack(spacing:6) {
     ForEach(tier) { m in
      HStack(spacing:4) {
       Circle().fill(m.entry.rank == 0 ? CrewDeck.hex(0xE9C46A) : CrewDeck.color(m.live.state)).frame(width:6,height:6)
       Text(m.entry.name).font(.system(size:12,weight:.semibold,design:.rounded)).foregroundStyle(CrewDeck.ink).lineLimit(1).fixedSize()
      }
     }
    }
   }
  }
 }
}

// MARK: - One crew card

struct CrewDeckCard: View {
 let member: DeckMember
 var openMeeting: () -> Void = {}

 var body: some View {
  let e = member.entry, s = member.live.state
  VStack(alignment:.leading,spacing:9) {
   HStack(spacing:10) {
    CrewFaceView(look:e.look).frame(width:40,height:40)
     .background(RoundedRectangle(cornerRadius:8).fill(Color.white.opacity(0.04)))
    VStack(alignment:.leading,spacing:2) {
     Text(e.name).font(.system(size:14,weight:.bold,design:.rounded)).foregroundStyle(CrewDeck.ink).lineLimit(1).minimumScaleFactor(0.8)
     HStack(spacing:6) {
      Text(CrewDeck.rankWord(e.rank)).font(.system(size:8.5,weight:.heavy,design:.rounded)).tracking(0.6)
       .foregroundStyle(CrewDeck.palette(e.look).accent).padding(.horizontal,5).padding(.vertical,2)
       .background(Capsule().fill(CrewDeck.palette(e.look).accent.opacity(0.13))).fixedSize()
      Text(e.title).font(.system(size:11,design:.rounded)).foregroundStyle(CrewDeck.dim).lineLimit(1).minimumScaleFactor(0.8)
     }
    }
    Spacer(minLength:0)
    HStack(spacing:4) {
     Circle().fill(CrewDeck.color(s)).frame(width:7,height:7)
     Text(CrewDeck.word(s)).font(.system(size:10.5,weight:.semibold,design:.rounded)).foregroundStyle(CrewDeck.color(s))
    }
   }
   Text(member.live.detail).font(.system(size:11,design:.rounded)).foregroundStyle(CrewDeck.dim).fixedSize(horizontal:false,vertical:true)
   VStack(alignment:.leading,spacing:3) {
    Text("JOBS").font(.system(size:9,weight:.heavy,design:.rounded)).tracking(0.8).foregroundStyle(CrewDeck.dim)
    ForEach(e.jobs,id:\.self) { j in
     HStack(alignment:.top,spacing:5) {
      Text("•").font(.system(size:11)).foregroundStyle(CrewDeck.palette(e.look).accent)
      Text(j).font(.system(size:11.5,design:.rounded)).foregroundStyle(CrewDeck.ink.opacity(0.92)).fixedSize(horizontal:false,vertical:true)
     }
    }
   }
   if !e.experiment.isEmpty {
    VStack(alignment:.leading,spacing:4) {
     HStack(spacing:5) {
      Image(systemName:"flask").font(.system(size:10)).foregroundStyle(CrewDeck.hex(0x9DB4FF))
      Text("EXPERIMENT").font(.system(size:9,weight:.heavy,design:.rounded)).tracking(0.8).foregroundStyle(CrewDeck.hex(0x9DB4FF))
      Spacer(minLength:0)
      Text("kept \(e.kept) · tossed \(e.tossed)").font(.system(size:9.5,design:.rounded)).foregroundStyle(CrewDeck.dim)
     }
     Text(e.experiment).font(.system(size:11.5,weight:.medium,design:.rounded)).foregroundStyle(CrewDeck.ink).fixedSize(horizontal:false,vertical:true)
     if !e.score.isEmpty { Text("Score: " + e.score).font(.system(size:10.5,design:.rounded)).foregroundStyle(CrewDeck.dim) }
    }
    .padding(8).frame(maxWidth:.infinity,alignment:.leading)
    .background(RoundedRectangle(cornerRadius:7).fill(CrewDeck.hex(0x4361EE,0.08)))
   }
   Button(action:openMeeting) {
    Label("Message in the meeting room",systemImage:"bubble.left.and.bubble.right").font(.system(size:11,weight:.semibold,design:.rounded))
   }.buttonStyle(.borderless).foregroundStyle(CrewDeck.palette(e.look).accent)
  }
  .padding(12).frame(maxWidth:.infinity,alignment:.topLeading)
  .background(RoundedRectangle(cornerRadius:11).fill(CrewDeck.card))
  .overlay(RoundedRectangle(cornerRadius:11).stroke(CrewDeck.color(s).opacity(s == .working ? 0.45 : 0.0),lineWidth:1.2))
  .overlay(RoundedRectangle(cornerRadius:11).stroke(CrewDeck.line,lineWidth:1))
  .accessibilityElement(children:.combine)
 }
}

// A pixel head for the cards.
struct CrewFaceView: View {
 let look: String
 var body: some View {
  Canvas { ctx,size in
   let p = CrewDeck.palette(look), u = min(size.width,size.height) / 12
   func b(_ x: Double,_ y: Double,_ w: Double,_ h: Double,_ c: Color) { ctx.fill(Path(CGRect(x:x * u,y:y * u,width:w * u,height:h * u)),with:.color(c)) }
   b(3,9,6,3,p.shirt)
   b(3,2,6,7,p.skin)
   b(2,1,8,2,p.hair); b(2,1,1,5,p.hair); b(9,1,1,5,p.hair)
   if look == "rose" || look == "mint" { b(2,3,1,6,p.hair); b(9,3,1,6,p.hair) }
   b(4,5,1,1,CrewDeck.hex(0x1A1A1A)); b(7,5,1,1,CrewDeck.hex(0x1A1A1A))
   b(5,7,2,1,CrewDeck.hex(0xB0605A))
   if look == "boss" { b(5,9,2,3,p.accent) }
   if look == "watcher" { b(3,4,6,1,p.accent.opacity(0.7)) }
  }
 }
}

// MARK: - The pixel office

struct CrewOfficeView: View {
 let members: [DeckMember]
 var reduceMotion = false
 static let logical = CGSize(width:960,height:400)

 var body: some View {
  TimelineView(.animation(minimumInterval:1.0 / 10,paused:reduceMotion)) { tl in
   Canvas { ctx,size in
    let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate
    let k = size.width / Self.logical.width
    ctx.scaleBy(x:k,y:k)
    OfficePainter(ctx:ctx,members:members,t:t,now:tl.date).paint()
   }
  }
  .accessibilityElement(children:.ignore)
  .accessibilityLabel("Crew office picture. " + members.map { "\($0.entry.name), \(CrewDeck.word($0.live.state))" }.joined(separator:". "))
 }
}

struct OfficePainter {
 let ctx: GraphicsContext
 let members: [DeckMember]
 let t: Double
 let now: Date

 func r(_ x: Double,_ y: Double,_ w: Double,_ h: Double,_ c: Color) { ctx.fill(Path(CGRect(x:x,y:y,width:w,height:h)),with:.color(c)) }
 func label(_ s: String,_ x: Double,_ y: Double,size: Double = 9,color: Color = CrewDeck.dim,weight: Font.Weight = .heavy) {
  ctx.draw(Text(s).font(.system(size:size,weight:weight,design:.monospaced)).foregroundColor(color),at:CGPoint(x:x,y:y),anchor:.center)
 }

 var hour: Int { Calendar.current.component(.hour,from:now) }
 var night: Bool { hour < 7 || hour >= 19 }

 func paint() {
  room()
  bossOffice()
  lounge()
  // Desks: Friday centre stage, crew and trainees on the right.
  let crew = members.filter { $0.entry.rank >= 2 }
  if let friday = members.first(where:{ $0.entry.rank == 1 }) { desk(friday,x:395,y:200,big:true) }
  let cols = max(2,(crew.count + 1) / 2)
  for (i,m) in crew.enumerated() {
   let col = i % cols, row = i / cols
   let x = 600 + Double(col) * (330 / Double(cols)), y = 150 + Double(row) * 140
   desk(m,x:x,y:y,big:false)
  }
  // Idle members sleep in the lounge.
  let resting = members.filter { $0.entry.rank > 0 && $0.live.state == .idle }
  for (i,m) in resting.prefix(3).enumerated() { sofaSleeper(m,slot:i) }
  if let boss = members.first(where:{ $0.entry.rank == 0 }) { bossAtDesk(boss) }
  experimentsBoard()
 }

 // Back wall, windows with the real sky for this hour, floor tiles.
 func room() {
  r(0,0,960,400,CrewDeck.hex(0x15161B))
  r(0,0,960,92,CrewDeck.hex(0x1D1F27))
  r(0,90,960,3,CrewDeck.hex(0x2C2F3A))
  for i in 0..<24 { for j in 0..<6 {
   let shade = (i + j) % 2 == 0 ? CrewDeck.hex(0x191A20) : CrewDeck.hex(0x1B1C23)
   r(Double(i) * 40,93 + Double(j) * 52,40,52,shade)
  } }
  for wx in [270.0,470.0,670.0] {
   r(wx,14,150,58,CrewDeck.hex(0x2C2F3A))
   r(wx + 4,18,142,50,night ? CrewDeck.hex(0x0B1430) : CrewDeck.hex(0x7FB7E6))
   if night {
    for s in 0..<7 { let sx = wx + 10 + Double((s * 37) % 130), sy = 22 + Double((s * 13) % 40)
     r(sx,sy,2,2,Color.white.opacity(0.4 + 0.4 * abs(sin(t * 0.8 + Double(s))))) }
    r(wx + 110,24,10,10,CrewDeck.hex(0xF3EBC8))
   } else {
    r(wx + 20 + (t * 3).truncatingRemainder(dividingBy:110),30,24,6,Color.white.opacity(0.85))
   }
   r(wx + 73,18,4,50,CrewDeck.hex(0x2C2F3A))
  }
  // Wall clock with the real time.
  let f = DateFormatter(); f.dateFormat = "h:mm"
  r(870,24,70,30,CrewDeck.hex(0x0C0D10)); label(f.string(from:now),905,39,size:14,color:CrewDeck.hex(0x34D399))
  label("THE CREW",905,64,size:8)
 }

 func bossOffice() {
  r(10,100,230,150,CrewDeck.hex(0x1F1B16))
  r(10,100,230,3,CrewDeck.hex(0xE9C46A,0.6))
  r(238,100,3,150,CrewDeck.hex(0x9DB4FF,0.25))   // glass wall
  label("BOSS'S OFFICE",125,114,color:CrewDeck.hex(0xE9C46A))
  r(20,20,90,60,CrewDeck.hex(0x2A2418)); label("GOALS",65,34,size:8,color:CrewDeck.hex(0xE9C46A))
  for i in 0..<3 { r(30,44 + Double(i) * 10,70,4,CrewDeck.hex(0xE9C46A,0.35)) }
  // Plant.
  r(208,196,18,22,CrewDeck.hex(0x6B4A2E)); r(202,176,30,22,CrewDeck.hex(0x2E8B57)); r(210,166,14,14,CrewDeck.hex(0x3CB371))
  // Big desk.
  r(60,190,130,14,CrewDeck.hex(0x6B4A2E)); r(64,204,8,30,CrewDeck.hex(0x4E3520)); r(178,204,8,30,CrewDeck.hex(0x4E3520))
  r(150,176,26,14,CrewDeck.hex(0x2C2F3A))
 }

 func bossAtDesk(_ m: DeckMember) {
  // The boss's chair waits for him: an empty high-back chair with a nameplate.
  r(110,150,32,38,CrewDeck.hex(0x3B2A1E)); r(106,186,40,6,CrewDeck.hex(0x3B2A1E))
  r(90,192,64,10,CrewDeck.hex(0xE9C46A,0.18)); label(m.entry.name.uppercased(),122,197,size:7,color:CrewDeck.hex(0xE9C46A))
 }

 func lounge() {
  r(10,268,230,122,CrewDeck.hex(0x1A1D22))
  label("LOUNGE",125,282)
  // Sofa.
  r(30,330,180,14,CrewDeck.hex(0x3A4A6B)); r(30,312,180,20,CrewDeck.hex(0x2E3B57)); r(24,312,10,40,CrewDeck.hex(0x2E3B57)); r(206,312,10,40,CrewDeck.hex(0x2E3B57))
  // Coffee machine with steam.
  r(214,284,20,24,CrewDeck.hex(0x2C2F3A)); r(219,290,10,6,CrewDeck.hex(0xF0605D,0.7))
  for s in 0..<3 { let y = 280 - (t * 8 + Double(s) * 6).truncatingRemainder(dividingBy:18); r(222 + Double(s % 2) * 3,y,2,2,Color.white.opacity(0.25)) }
 }

 // A whiteboard: one row per running experiment, coloured by its owner, with kept/tossed ticks.
 func experimentsBoard() {
  let rows = members.filter { !$0.entry.experiment.isEmpty }
  let x = 310.0, y = 300.0, w = 170.0, h = 22 + Double(max(rows.count,1)) * 11
  r(x - 4,y - 4,w + 8,h + 8,CrewDeck.hex(0x3A3D48)); r(x,y,w,h,CrewDeck.hex(0xE8E9EC))
  label("EXPERIMENTS",x + w / 2,y + 9,size:8,color:CrewDeck.hex(0x2A2D36))
  for (i,m) in rows.enumerated() {
   let ry = y + 20 + Double(i) * 11, p = CrewDeck.palette(m.entry.look)
   r(x + 8,ry,6,6,p.shirt)
   r(x + 18,ry + 2,(w - 60) * (0.5 + 0.5 * abs(sin(Double(m.id.count) * 1.7))),2,CrewDeck.hex(0x2A2D36,0.55))
   for k in 0..<min(m.entry.kept,4) { r(x + w - 34 + Double(k) * 6,ry,4,6,CrewDeck.hex(0x34D399)) }
   for k in 0..<min(m.entry.tossed,4) { r(x + w - 34 + Double(m.entry.kept + k) * 6,ry,4,6,CrewDeck.hex(0xF0605D)) }
  }
  r(x + 20,y + h + 4,4,24,CrewDeck.hex(0x3A3D48)); r(x + w - 24,y + h + 4,4,24,CrewDeck.hex(0x3A3D48))
 }

 // A person drawn in blocks; `seated` hides the legs behind the desk.
 func person(_ m: DeckMember,x: Double,y: Double,u: Double,typing: Bool,asleep: Bool) {
  let p = CrewDeck.palette(m.entry.look)
  func b(_ bx: Double,_ by: Double,_ w: Double,_ h: Double,_ c: Color) { r(x + bx * u,y + by * u,w * u,h * u,c) }
  b(1,8,8,6,p.shirt)                     // body
  b(2,1,6,7,p.skin)                      // head
  b(1,0,8,2,p.hair); b(1,0,1,4,p.hair); b(8,0,1,4,p.hair)
  if m.entry.look == "rose" || m.entry.look == "mint" { b(1,2,1,6,p.hair); b(8,2,1,6,p.hair) }
  if m.entry.look == "watcher" { b(2,3,6,1,p.accent.opacity(0.8)) }
  if asleep {
   b(3,5,2,0.5,CrewDeck.hex(0x1A1A1A)); b(6,5,2,0.5,CrewDeck.hex(0x1A1A1A))
  } else {
   let blink = (t + Double(m.id.count)).truncatingRemainder(dividingBy:4) < 0.15
   b(3,4.5,1,blink ? 0.4 : 1,CrewDeck.hex(0x1A1A1A)); b(6,4.5,1,blink ? 0.4 : 1,CrewDeck.hex(0x1A1A1A))
  }
  let tap = typing ? (sin(t * 14 + Double(m.id.count)) > 0 ? 1.0 : 0.0) : 0
  b(0,9 + tap,1,4,p.skin); b(9,9 + (1 - tap) * (typing ? 1 : 0),1,4,p.skin)   // hands
 }

 func desk(_ m: DeckMember,x: Double,y: Double,big: Bool) {
  let s = m.live.state, p = CrewDeck.palette(m.entry.look)
  let w = big ? 150.0 : 110.0
  // Floor rug in their colour.
  r(x - w / 2 - 6,y + 40,w + 12,10,p.accent.opacity(0.08))
  // Person behind the desk when working, failing or unknown (ghosted); away/idle leave the chair empty.
  let sitting = s == .working || s == .failing
  if sitting { person(m,x:x - 15,y:y - (big ? 30 : 26),u:3,typing:s == .working,asleep:false) }
  if s == .unknown { ctx.drawLayer { l in l.opacity = 0.28; OfficePainter(ctx:l,members:members,t:0,now:now).person(m,x:x - 15,y:y - 26,u:3,typing:false,asleep:false) } }
  if !sitting && s != .unknown { r(x - 14,y - 12,28,26,CrewDeck.hex(0x2A2D36)) }   // empty chair back
  // Desk top and legs.
  r(x - w / 2,y + 14,w,10,CrewDeck.hex(0x4A3A2C)); r(x - w / 2 + 4,y + 24,6,20,CrewDeck.hex(0x3A2D22)); r(x + w / 2 - 10,y + 24,6,20,CrewDeck.hex(0x3A2D22))
  // Monitors (Friday gets three).
  let screens = big ? [-52.0,52] : [32.0]
  for (i,dx) in screens.enumerated() {
   let glow: Color
   switch s {
   case .working: glow = p.accent.opacity(0.55 + 0.35 * abs(sin(t * 3 + Double(i))))
   case .failing: glow = CrewDeck.hex(0xF0605D,sin(t * 6) > 0 ? 0.9 : 0.3)
   default: glow = CrewDeck.hex(0x22252E)
   }
   let mw = big ? 40.0 : 30.0
   r(x + dx - mw / 2,y - 16,mw,26,CrewDeck.hex(0x0C0D10)); r(x + dx - mw / 2 + 2,y - 14,mw - 4,20,glow)
   if s == .working { for ln in 0..<3 { r(x + dx - mw / 2 + 5,y - 11 + Double(ln) * 5,(mw - 12) * (0.4 + 0.6 * abs(sin(t + Double(ln + i)))),1.5,Color.black.opacity(0.45)) } }
   r(x + dx - 2,y + 10,4,4,CrewDeck.hex(0x0C0D10))
  }
  // Signs over the desk.
  if s == .away { r(x - 22,y - 48,44,14,CrewDeck.hex(0xF5B84A)); label("AWAY",x,y - 41,size:8,color:.black) }
  if s == .failing { label("!",x,y - 46,size:16,color:CrewDeck.hex(0xF0605D)) }
  if s == .unknown { label("?",x,y - 46,size:14,color:CrewDeck.dim) }
  if s == .idle { label("in lounge",x,y - 22,size:7.5,color:CrewDeck.dim,weight:.medium) }
  // Name plate.
  r(x - 40,y + 52,80,14,CrewDeck.hex(0x0C0D10,0.85))
  label(m.entry.name.uppercased(),x,y + 59,size:8,color:CrewDeck.color(s) == CrewDeck.color(.unknown) ? CrewDeck.dim : p.accent)
  r(x - 40,y + 52,3,14,CrewDeck.color(s))
 }

 func sofaSleeper(_ m: DeckMember,slot: Int) {
  let x = 46 + Double(slot) * 56, y = 296.0
  person(m,x:x,y:y,u:2.6,typing:false,asleep:true)
  let z = (t * 0.8 + Double(slot)).truncatingRemainder(dividingBy:3)
  label("z",x + 28 + z * 4,y - 4 - z * 6,size:8 + z * 2,color:Color.white.opacity(0.55 - z * 0.15),weight:.bold)
 }
}
