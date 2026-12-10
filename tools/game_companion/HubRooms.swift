import SwiftUI
import AppKit

// Calmer rooms (2026-12-08). Matthew: "inside the tabs are crowded ... make me the most effective, ready to use, user friendly tabs".
// Every pad now opens on a calm front page that answers ONE question:
//   today "What needs me?" · friday (chat + Talk) · money "Are we making money?" · crew "Who's doing what?" · mac "Is everything safe?"
// Each front has the same shape: a "brief ▸" line built from a fixed template on real data (never written by an AI), at most three
// things, at most one big button (in the brief line, so there is one place to act), and at most three "more:" links. Nothing was deleted: every full page is one tap away under "more:" (or ⌘K).
// New beginning's checks, built in: needs-you has one source (the same CONFIRM:/URGENT: pings his phone gets) and shows nothing filler
// when empty; real money is never mixed with practice money and always says where and when it was read; crew shows only the Crew of 5,
// with staleness; Forget keeps its "Are you sure?"; funnel numbers are read at run time from his private Helm-Private folder on this
// Mac and never written into this public repo. Nothing here sends, posts, spends or trades.

// MARK: the sales ledger (read-only, local files only)

// Reads ~/Claude/Helm-Private/ecs/send-log.csv, the "## SEND LOG" sections of outreach-batches/*.md (the sends before Nov 24) and
// replies-log.csv: the same records tools/pipeline_count.py counts, by the same rule (send_batch.sent_in_batch). Missing files mean
// "unknown", never zero. New beginning's review, 2026-12-08: the send log alone said 59 while the real all-time count was 94.
struct EcsLedger {
 struct Reply { let at: Date?; let name: String; let kind: String; var summary: String = "" }
 var emailed: Int?
 var replies: [Reply] = []
 var readAt: Date?
 var lastSendAt: Date?          // newest email in the send log
 var lastSendCount = 0          // emails sent that same day (Moncton)
 var todayReady: Int?           // today's batch (Send date = today in Moncton): emails in it; nil = no batch today
 var todaySent = 0              // ...and how many of them its SEND LOG shows as sent

 static var folder: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/Helm-Private/ecs",isDirectory:true) }

 // A small CSV reader: commas inside double quotes stay in the field, "" is a quote.
 static func rows(_ text: String) -> [[String]] {
  var rows: [[String]] = []
  var row: [String] = []
  var field = ""
  var quoted = false
  var chars = Array(text.replacingOccurrences(of:"\r\n",with:"\n"))
  chars.append("\n")
  var i = 0
  while i < chars.count {
   let ch = chars[i]
   if quoted {
    if ch == "\"" {
     if i + 1 < chars.count && chars[i + 1] == "\"" { field.append("\""); i += 1 } else { quoted = false }
    } else { field.append(ch) }
   } else if ch == "\"" { quoted = true }
   else if ch == "," { row.append(field); field = "" }
   else if ch == "\n" { row.append(field); field = ""; if row.contains(where:{ !$0.isEmpty }) { rows.append(row) }; row = [] }
   else { field.append(ch) }
   i += 1
  }
  return rows
 }

 static func table(_ name: String) -> [[String:String]]? {
  guard let text = try? String(contentsOf:folder.appendingPathComponent(name),encoding:.utf8) else { return nil }
  let all = rows(text)
  guard let header = all.first else { return [] }
  return all.dropFirst().map { r in
   var d: [String:String] = [:]
   for (i,key) in header.enumerated() where i < r.count { d[key.trimmingCharacters(in:.whitespaces)] = r[i] }
   return d
  }
 }

 static func date(_ s: String) -> Date? {
  let f = ISO8601DateFormatter()
  if let d = f.date(from:s) { return d }
  // The reply log writes minutes only ("2026-11-20T09:50-04:00").
  let g = DateFormatter(); g.locale = Locale(identifier:"en_US_POSIX"); g.dateFormat = "yyyy-MM-dd'T'HH:mmXXXXX"
  return g.date(from:s)
 }

 static func read() -> EcsLedger {
  var ledger = EcsLedger()
  var emailed: Set<String> = []
  var found = false
  var moncton = Calendar(identifier:.gregorian)
  moncton.timeZone = TimeZone(identifier:"America/Moncton") ?? .current
  let dayFormat = DateFormatter(); dayFormat.calendar = moncton; dayFormat.timeZone = moncton.timeZone; dayFormat.dateFormat = "yyyy-MM-dd"
  let today = dayFormat.string(from:Date())
  if let sends = table("send-log.csv") {
   found = true
   let times = sends.compactMap { date($0["sent_at"] ?? "") }
   if let newest = times.max() {
    ledger.lastSendAt = newest
    ledger.lastSendCount = times.filter { moncton.isDate($0,inSameDayAs:newest) }.count
   }
   emailed.formUnion(sends.compactMap { $0["to"]?.lowercased().trimmingCharacters(in:.whitespaces) }.filter { !$0.isEmpty })
  }
  let batches = folder.appendingPathComponent("outreach-batches",isDirectory:true)
  if let files = try? FileManager.default.contentsOfDirectory(at:batches,includingPropertiesForKeys:nil) {
   found = true
   for file in files where file.pathExtension == "md" {
    if let text = try? String(contentsOf:file,encoding:.utf8) {
     let sent = sentInBatch(text)
     emailed.formUnion(sent)
     // Today's batch: a real batch file (not a REVIEW draft) whose approvals say "- Send date: <today>".
     if !file.lastPathComponent.uppercased().contains("REVIEW"), text.range(of:#"(?m)^-\s*Send date:\s*"# + today,options:.regularExpression) != nil {
      // Only "Status: SEND" entries count, the same rule as send_batch.py (HOLD rows are skipped).
      let ready = text.components(separatedBy:"\n").filter { $0.range(of:#"^Status:\s*SEND\b"#,options:.regularExpression) != nil }.count
      ledger.todayReady = (ledger.todayReady ?? 0) + ready
      ledger.todaySent += sent.count
     }
    }
   }
  }
  if found { ledger.emailed = emailed.count }
  if let replies = table("replies-log.csv") {
   ledger.replies = replies.map { Reply(at:date($0["logged_at"] ?? ""),name:$0["name"] ?? "?",kind:($0["kind"] ?? "").trimmingCharacters(in:.whitespaces),summary:$0["summary"] ?? "") }
  }
  ledger.readAt = Date()
  return ledger
 }

 // Our own addresses never count as a business emailed.
 static let own: Set<String> = ["contact@eastcoastsocial.ca","eastcoastsocial.nb@gmail.com","hello@eastcoastsocial.ca"]

 // send_batch.sent_in_batch in Swift: the emails inside a batch file's "## SEND LOG" section, else its "To:" lines; no SEND LOG
 // section means nothing was sent from that file (drafts, reviews and sourcing lists count zero).
 static func sentInBatch(_ text: String) -> Set<String> {
  let lines = text.components(separatedBy:"\n")
  guard let start = lines.firstIndex(where:{ $0.range(of:#"^##\s+SEND LOG"#,options:.regularExpression) != nil }) else { return [] }
  var section: [String] = []
  for line in lines[(start + 1)...] {
   if line.range(of:#"^##\s"#,options:.regularExpression) != nil { break }
   section.append(line)
  }
  func emails(_ s: String,_ pattern: String) -> Set<String> {
   guard let re = try? NSRegularExpression(pattern:pattern,options:[.anchorsMatchLines]) else { return [] }
   let ns = s as NSString
   return Set(re.matches(in:s,range:NSRange(location:0,length:ns.length)).map { ns.substring(with:$0.range(at:$0.numberOfRanges > 1 ? 1 : 0)).lowercased() })
  }
  var found = emails(section.joined(separator:"\n"),#"[\w.+-]+@[\w-]+(?:\.[\w-]+)+"#)
  if found.subtracting(own).isEmpty { found = emails(text,#"^To:\s*(\S+@\S+)"#) }
  return found.subtracting(own)
 }

 // A spam report is not a reply. Everything else in the log is a real person answering.
 var repliedNames: Set<String> { Set(replies.filter { $0.kind.lowercased() != "spam-report" }.map { $0.name }) }
 var yesNames: Set<String> { Set(replies.filter { $0.kind.uppercased() == "YES" }.map { $0.name }) }
 var newest: Reply? { replies.filter { $0.kind.lowercased() != "spam-report" }.max { ($0.at ?? .distantPast) < ($1.at ?? .distantPast) } }

 static func kindWords(_ kind: String) -> String {
  switch kind.uppercased() {
  case "YES": return "said yes"
  case "STOP": return "said no thanks"
  case "SAMPLES-SENT": return "samples sent"
  case "QUESTION": return "asked a question"
  default: return kind.lowercased()
  }
 }
}

@MainActor final class EcsLedgerModel: ObservableObject {
 static let shared = EcsLedgerModel()
 @Published var ledger = EcsLedger()
 func load() { ledger = EcsLedger.read() }
 // The red Home re-reads with every room refresh: off the main thread, and only publishes when something changed (no redraw a minute).
 func reloadIfChanged() {
  Task {
   let fresh = await Task.detached(priority:.utility) { EcsLedger.read() }.value
   let key: (EcsLedger) -> [String] = { l in [String(l.emailed ?? -1),"\(l.lastSendAt?.timeIntervalSince1970 ?? 0)|\(l.lastSendCount)|\(l.todayReady ?? -1)|\(l.todaySent)"] + l.replies.map { "\($0.at?.timeIntervalSince1970 ?? 0)|\($0.name)|\($0.kind)|\($0.summary)" } }
   if key(fresh) != key(ledger) { ledger = fresh }
  }
 }
}

// MARK: the room fronts

extension CompanionInterfaceView {
 // The front shows on a pad's own page until he opens something under "more:".
 var baseShowsFront: Bool { !hub.baseDeep && BaseUnit.pad(for:hub.section)?.home == hub.section && BaseUnit.frontSections.contains(hub.section) }

 @ViewBuilder var baseFront: some View {
  switch hub.section {
  case .home: baseTodayFront
  case .friday: baseFridayFront
  case .ecs: baseMoneyFront
  case .jobs: baseCrewFront
  case .shield: baseMacFront
  case .memory: baseMemoryFront
  default: hubContent
  }
 }

 func baseOpen(_ section: HubSection) { hub.baseDeep = true; if hub.section != section { hubSelect(section) } }

 // One room: the question, the brief line (with at most one button), the things, then "more:".
 func baseRoom<Content: View>(_ question: String,brief: String,action: (String,() -> Void)? = nil,more: [(String,() -> Void)] = [],
                               wide: Bool = false,
                               @ViewBuilder _ content: () -> Content) -> some View {
  ScrollView {
   VStack(alignment:.leading,spacing:14) {
    Text(question).font(.system(size:hub.compact ? 22 : 26,weight:.heavy)).foregroundStyle(BaseUnit.ink)
     .accessibilityAddTraits(.isHeader)
    HStack(alignment:.center,spacing:12) {
     Text("brief ▸").font(.system(size:12,weight:.medium,design:.monospaced)).foregroundStyle(BaseUnit.orange).accessibilityHidden(true)
     Text(brief).font(.system(size:15)).foregroundStyle(BaseUnit.ink).fixedSize(horizontal:false,vertical:true)
      .accessibilityLabel("Brief: \(brief)")
     Spacer(minLength:8)
     if let action = action {
      Button(action:action.1) {
       Text(action.0).font(.system(size:14,weight:.bold)).foregroundStyle(Color.white)
        .padding(.horizontal,18).frame(minHeight:40)
        .background(RoundedRectangle(cornerRadius:11).fill(BaseUnit.orange))
        .overlay(RoundedRectangle(cornerRadius:11).stroke(BaseUnit.orangeDeep,lineWidth:1.5))
        .contentShape(RoundedRectangle(cornerRadius:11))
      }
      .buttonStyle(.plain).disabled(DesignPreview.enabled)
     }
    }
    .padding(14)
    .background(RoundedRectangle(cornerRadius:12).fill(BaseUnit.orange.opacity(0.07)))
    .overlay(RoundedRectangle(cornerRadius:12).stroke(BaseUnit.orange.opacity(0.3),lineWidth:1))
    content()
    if !more.isEmpty { baseMoreRow(more) }
   }
   .padding(.horizontal,hub.compact ? 14 : 22).padding(.top,4).padding(.bottom,18)
   // wide rooms (the private pad) grow with the window and sit in the middle, so full screen isn't half empty (2026-12-08)
   .frame(maxWidth:wide ? 1180 : (BaseUnit.red ? 1180 : 860),alignment:.leading)
   .frame(maxWidth:.infinity,alignment:wide ? .center : .leading)
  }
  .scrollIndicators(.hidden)
 }

 func baseMoreRow(_ links: [(String,() -> Void)]) -> some View {
  HStack(spacing:8) {
   Text("more:").font(.system(size:12,design:.monospaced)).foregroundStyle(BaseUnit.sub).accessibilityHidden(true)
   HStack(spacing:8) {
     ForEach(Array(links.prefix(3).enumerated()),id:\.offset) { _,link in
      Button(action:link.1) {
       Text(link.0).font(.system(size:12.5,design:.monospaced)).foregroundStyle(BaseUnit.ink)
        .padding(.horizontal,12).frame(minHeight:32)
        .overlay(RoundedRectangle(cornerRadius:8).stroke(BaseUnit.bodyHi,lineWidth:1))
        .contentShape(Rectangle())
      }
      .buttonStyle(.plain).accessibilityLabel("More: \(link.0)")
     }
   }
   Spacer(minLength:0)
  }
  .padding(.top,4)
 }

 func baseThing<Content: View>(@ViewBuilder _ content: () -> Content) -> some View {
  VStack(alignment:.leading,spacing:6) { content() }
   .padding(14).frame(maxWidth:.infinity,alignment:.topLeading)
   .background(RoundedRectangle(cornerRadius:12).fill(BaseUnit.bezel))
   .overlay(RoundedRectangle(cornerRadius:12).stroke(BaseUnit.bodyHi.opacity(0.7),lineWidth:1))
 }

 func baseTile(_ label: String,_ value: String,_ foot: String) -> some View {
  baseThing {
   Text(label).font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
   Text(value).font(.system(size:20,weight:.heavy)).foregroundStyle(BaseUnit.ink).lineLimit(1).minimumScaleFactor(0.6)
   Text(foot).font(.system(size:11)).foregroundStyle(BaseUnit.sub).fixedSize(horizontal:false,vertical:true)
  }
 }

 func baseSmallButton(_ title: String,primary: Bool = false,_ action: @escaping () -> Void) -> some View {
  Button(action:action) {
   Text(title).font(.system(size:13,weight:.semibold)).foregroundStyle(primary ? Color.white : BaseUnit.ink)
    .padding(.horizontal,14).frame(minHeight:32)
    .background(RoundedRectangle(cornerRadius:9).fill(primary ? BaseUnit.orange : BaseUnit.pad))
    .contentShape(RoundedRectangle(cornerRadius:9))
  }
  .buttonStyle(.plain)
 }

 // MARK: shared numbers

 // Real money only: Stripe's read-only key. No key or no read = said plainly, never a zero.
 var baseRealMoney: (value: String,foot: String) {
  if !sales.hasKey { return ("not tracked","Stripe isn't connected to The Helm") }
  guard let s = sales.sales else { return ("unknown","couldn't read Stripe yet") }
  let money = s.month.revenue.sorted { $0.key < $1.key }.map { $0.value.formatted(.currency(code:$0.key.uppercased())) }.joined(separator:" + ")
  let when = sales.lastRefresh == .distantPast ? "" : "as of \(crewChatTime(sales.lastRefresh)), "
  return (money.isEmpty ? "$0" : money,"\(s.month.orders) order\(s.month.orders == 1 ? "" : "s") in 30 days · " + when + "from Stripe" + (s.testMode ? " (test mode)" : ""))
 }

 // The crew today (Matthew, 2026-12-08: only Friday, NB2 and New beginning; Roxy and LC-Pixels are retired).
 // Newest room post per desk; parked chats never show here. The name "Five" is history: the count is taken from this list.
 var baseCrewFive: [(name: String,what: String,at: Date?)] {
  func newest(_ match: (String) -> Bool) -> RoomMessage? {
   meeting.messages.filter { match($0.author) }.max { ($0.date ?? .distantPast) < ($1.date ?? .distantPast) }
  }
  let desks: [(String,(String) -> Bool)] = [
   ("Friday",{ $0.hasPrefix("Friday") }),
   ("NB2",{ $0.contains("NB2") }),
   ("New beginning",{ $0.localizedCaseInsensitiveContains("New beginning") }),
  ]
  return desks.map { desk in
   if desk.0 == "Friday" && live.running { return (desk.0,"live with you now",Date()) }
   guard let post = newest(desk.1) else { return (desk.0,meeting.messages.isEmpty ? "loading…" : "no room post loaded",nil) }
   return (desk.0,MeetingData.brief(post.text,limit:70),post.date)
  }
 }

 // MARK: today

 var baseTodayFront: some View {
  let cards = meeting.threadFailed ? [] : Array(deckOkCards.prefix(2))
  let total = meeting.threadFailed ? 0 : deckOkCards.count
  let brief: String = {
   if meeting.threadFailed { return GitHubRead.limitMessage() ?? "I can't see what needs you: couldn't reach the crew's messages." }
   if meeting.messages.isEmpty { return meeting.loading ? "Checking the crew's messages…" : "The crew's messages haven't loaded yet." }
   return total == 0 ? "Nothing needs you right now." : "\(total) \(total == 1 ? "thing needs" : "things need") you."
  }()
  let money = baseRealMoney
  let ledger = EcsLedgerModel.shared.ledger
  let crew = baseCrewFive
  let fresh = crew.filter { ($0.at.map { Date().timeIntervalSince($0) < 86400 }) ?? false }.count
  return baseRoom("What needs me?",brief:brief,
                  action:total > 2 ? ("See all \(total)",{ hubHomeOpenRoom(0) }) : nil,
                  more:[("messages",{ hubHomeOpenRoom(6) }),("refresh",{ Task { await hubRefreshAll(); EcsLedgerModel.shared.load() } })]) {
   ForEach(cards) { message in
    let body = message.text.drop { $0 != ":" }.dropFirst().trimmingCharacters(in:.whitespacesAndNewlines)
    baseThing {
     Text(MeetingData.brief(body,limit:140)).font(.system(size:15,weight:.semibold)).foregroundStyle(BaseUnit.ink).fixedSize(horizontal:false,vertical:true)
     Text("from \(message.author)" + (message.date.map { " · \(crewChatTime($0))" } ?? "")).font(.system(size:11.5)).foregroundStyle(BaseUnit.sub)
     HStack(spacing:8) {
      baseSmallButton("Yes",primary:true) { meeting.draft = "Yes, go ahead."; meeting.compose(to:0); hubHomeOpenRoom(5) }
       .help("Opens a reply with a yes typed in. You still press Post.")
      baseSmallButton("Not now") { hub.dismissed.insert(message.id) }.help("Hides it until The Helm is closed")
     }
     .padding(.top,4)
    }
   }
   HStack(alignment:.top,spacing:10) {
    baseTile("earned · 30 days",money.value,money.foot)
    baseTile("emails sent",ledger.emailed.map { String($0) } ?? "unknown",ledger.emailed == nil ? "couldn't read the send logs on this Mac" : "all time · from the send logs on this Mac")
    baseTile("crew active today","\(fresh) of \(crew.count)",meeting.messages.isEmpty ? "loading the crew's messages…" : "posted in the last 24 h · from the crew's messages")
   }
  }
  .onAppear { EcsLedgerModel.shared.load() }
 }

 // MARK: friday

 var baseFridayFront: some View {
  let brief = live.running ? "She's live and listening." : (c.listening ? "She's listening." : "Type to her below, or tap Talk to speak.")
  return baseRoom("Friday",brief:brief,action:(baseTalkWords,{ mainAction() }),
                  more:[(hub.voiceOpen ? "hide voice & hands" : "voice & hands",{ withAnimation(.easeOut(duration:0.2)) { hub.voiceOpen.toggle() } }),
                        ("helper",{ baseOpen(.helper) }),("everything else",{ baseOpen(.friday) })]) {
   FridayMeSection(reduceMotion:reduceMotion)
   if hub.voiceOpen || live.running {
    baseThing {
     if live.running { modePill }
     controlBar(compact:true)
     seesRow
     Text("Voice shares your microphone and screens with Google while it is on.").font(.system(size:12)).foregroundStyle(BaseUnit.sub)
    }
   }
  }
 }

 // MARK: money

 var baseMoneyFront: some View {
  let money = baseRealMoney
  let ledger = EcsLedgerModel.shared.ledger
  let replied = ledger.repliedNames.count
  let yes = ledger.yesNames.count
  let brief: String = {
   if let s = sales.sales, s.month.orders > 0 { return "Real money in the last 30 days: \(money.value)." }
   if let r = ledger.newest { return "No real money yet. Latest reply: \(r.name), \(EcsLedger.kindWords(r.kind))." }
   return sales.hasKey ? "No real money yet in the last 30 days." : "Real money isn't tracked yet: Stripe isn't connected."
  }()
  return baseRoom("Are we making money?",brief:brief,
                  more:[("east coast social",{ baseOpen(.ecs) }),("store",{ baseOpen(.store) }),("practice robots (fake money)",{ baseOpen(.stocks) })]) {
   if let r = ledger.newest {
    baseThing {
     Text("latest reply").font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
     Text("\(r.name) · \(EcsLedger.kindWords(r.kind))").font(.system(size:16,weight:.bold)).foregroundStyle(BaseUnit.ink)
     Text((r.at.map { "logged \(crewChatTime($0)) · " } ?? "") + "from the reply log on this Mac").font(.system(size:11)).foregroundStyle(BaseUnit.sub)
    }
   }
   baseTile("real money · 30 days",money.value,money.foot)
   baseThing {
    Text("the road to a paying client").font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
    HStack(spacing:6) {
     baseFunnelStep(ledger.emailed.map { String($0) } ?? "?","emailed")
     baseFunnelArrow
     baseFunnelStep(ledger.readAt == nil ? "?" : String(replied),"replied")
     baseFunnelArrow
     baseFunnelStep(ledger.readAt == nil ? "?" : String(yes),"said yes")
     baseFunnelArrow
     baseFunnelStep("?","paying")
    }
    Text((ledger.readAt.map { "as of \(crewChatTime($0)), " } ?? "") + "from the logs on this Mac · paying isn't tracked yet")
     .font(.system(size:11)).foregroundStyle(BaseUnit.sub).fixedSize(horizontal:false,vertical:true)
   }
  }
  .onAppear { EcsLedgerModel.shared.load() }
 }

 func baseFunnelStep(_ number: String,_ label: String) -> some View {
  VStack(spacing:2) {
   Text(number).font(.system(size:20,weight:.heavy)).foregroundStyle(BaseUnit.ink)
   Text(label).font(.system(size:11)).foregroundStyle(BaseUnit.sub).lineLimit(1).minimumScaleFactor(0.7)
  }
  .frame(maxWidth:.infinity)
  .accessibilityElement(children:.combine)
 }

 var baseFunnelArrow: some View { Text("→").font(.system(size:14)).foregroundStyle(BaseUnit.sub).accessibilityHidden(true) }

 // MARK: crew

 var baseCrewFront: some View {
  let crew = baseCrewFive
  let approvals = meeting.threadFailed ? 0 : deckOkCards.count
  let working = crew.filter { ($0.at.map { Date().timeIntervalSince($0) < CrewData.workingWindow }) ?? false }.count
  let brief: String = {
   if meeting.messages.isEmpty { return meeting.loading ? "Reading the crew's messages…" : "The crew's messages haven't loaded yet." }
   let w = working == 0 ? "Nobody posted in the last 30 minutes." : "\(working) of \(crew.count) posted in the last 30 minutes."
   return approvals == 0 ? w : w + " \(approvals == 1 ? "One thing waits" : "\(approvals) things wait") on you."
  }()
  return baseRoom("Who's doing what?",brief:brief,action:approvals > 0 ? ("Go to today",{ hub.baseDeep = false; hubSelect(.home) }) : nil,
                  more:[("messages",{ hubHomeOpenRoom(6) }),("jobs",{ baseOpen(.jobs) })] + (RedFront.shows(.crewStation) ? [("crew station",{ baseOpen(.crewStation) })] : [])) {
   baseThing {
    ForEach(Array(crew.enumerated()),id:\.offset) { index,desk in
     let age = desk.at.map { Date().timeIntervalSince($0) }
     let stale = age.map { $0 > 86400 } ?? true
     let dot = age.map { $0 < CrewData.workingWindow ? HubTheme.green : ($0 < 86400 ? HubTheme.sage : HubTheme.amber) } ?? BaseUnit.sub.opacity(0.5)
     HStack(alignment:.top,spacing:12) {
      Circle().fill(dot).frame(width:9,height:9).padding(.top,5).accessibilityHidden(true)
      Text(desk.name).font(.system(size:14.5,weight:.semibold)).foregroundStyle(BaseUnit.ink).frame(width:hub.compact ? 92 : 120,alignment:.leading)
      VStack(alignment:.leading,spacing:3) {
       Text(desk.what).font(.system(size:13.5)).foregroundStyle(BaseUnit.ink).lineLimit(2).fixedSize(horizontal:false,vertical:true)
       Text(desk.at.map { "last post \(CrewData.ago($0))" } ?? "no post loaded").font(.system(size:11)).foregroundStyle(BaseUnit.sub)
      }
      Spacer(minLength:0)
     }
     .opacity(stale ? 0.5 : 1)
     .accessibilityElement(children:.combine)
     if index < crew.count - 1 { Divider().overlay(BaseUnit.bodyHi.opacity(0.5)) }
    }
   }
  }
 }

 // MARK: mac

 var baseMacFront: some View {
  let g = guardWatch
  let shield = GuardShield.summary(g.results)
  let runs = ventures.runs ?? []
  var newest: [String:AutomationRun] = [:]
  for run in runs where (newest[run.name]?.created ?? .distantPast) < (run.created ?? .distantPast) { newest[run.name] = run }
  let failing = newest.values.filter { $0.isFailing }.map { $0.name }.sorted()
  let when = g.lastChecked.map { "checked \(CrewData.ago($0))" } ?? "not checked since The Helm opened"
  // Anything known to be wrong wins (lockdown, a failing check or job). Only all-clear checks with no failing job say SAFE.
  let verdict: GuardVerdict = (g.locked || shield.verdict == .warn || !failing.isEmpty) ? .warn : shield.verdict
  let ringColor: Color = verdict == .ok ? HubTheme.green : (verdict == .warn ? HubTheme.amber : BaseUnit.sub)
  let ringWord = verdict == .ok ? "SAFE" : (verdict == .warn ? "LOOK" : "?")
  let jobsWords = failing.isEmpty ? "" : " \(failing.count) daily job\(failing.count == 1 ? " is" : "s are") failing."
  let brief: String = {
   if g.locked { return "Lockdown is on." + jobsWords }
   if g.results.isEmpty { return "Your Mac hasn't been checked since The Helm opened." + jobsWords }
   return "\(shield.line) (\(when))" + jobsWords
  }()
  return baseRoom("Is everything safe?",brief:brief,action:(g.checking ? "Checking…" : "Run a check now",{ Task { await g.runChecks() } }),
                  more:[("safety checks",{ baseOpen(.shield) }),("daily jobs",{ baseOpen(.systems) })] + (RedFront.shows(.hacking) ? [("more tools",{ baseOpen(.hacking) })] : [("accounts & keys",{ baseOpen(.accounts) })])) {
   HStack(alignment:.center,spacing:22) {
    ZStack {
     Circle().stroke(ringColor.opacity(0.25),lineWidth:10)
     Circle().stroke(ringColor,lineWidth:10).opacity(verdict == .unknown ? 0.35 : 1)
     Text(ringWord).font(.system(size:20,weight:.heavy,design:.monospaced)).foregroundStyle(ringColor)
    }
    .frame(width:118,height:118)
    .accessibilityElement(children:.ignore).accessibilityLabel(ringWord == "?" ? "Not checked yet" : ringWord == "SAFE" ? "Safe" : "Needs a look")
    VStack(alignment:.leading,spacing:12) {
     baseLight(g.results.isEmpty ? .unknown : (g.results.contains { $0.verdict == .warn } ? .warn : .ok),"Mac checks",g.results.isEmpty ? "not run yet" : shield.line)
     baseLight(g.locked ? .warn : .ok,"Lockdown",g.locked ? "on: Friday's hands are off" : "off")
     baseLight(ventures.runs == nil ? .unknown : (failing.isEmpty ? .ok : .warn),"Daily jobs",
               ventures.runs == nil ? (ventures.failed ? "couldn't reach GitHub" : "loading…") : (failing.isEmpty ? "none failing" : "failing: " + failing.prefix(2).joined(separator:", ") + (failing.count > 2 ? " +\(failing.count - 2)" : "")))
    }
   }
   .padding(.vertical,6)
  }
 }

 func baseLight(_ verdict: GuardVerdict,_ title: String,_ detail: String) -> some View {
  HStack(alignment:.top,spacing:10) {
   Circle().fill(verdict == .ok ? HubTheme.green : (verdict == .warn ? HubTheme.amber : BaseUnit.sub.opacity(0.5))).frame(width:10,height:10).padding(.top,4)
   VStack(alignment:.leading,spacing:1) {
    Text(title).font(.system(size:14,weight:.semibold)).foregroundStyle(BaseUnit.ink)
    Text(detail).font(.system(size:12)).foregroundStyle(BaseUnit.sub).lineLimit(2)
   }
  }
  .accessibilityElement(children:.combine)
 }

 // MARK: memory

 var baseMemoryFront: some View {
  VStack(alignment:.leading,spacing:8) {
   Text("What does Friday remember?").font(.system(size:hub.compact ? 22 : 26,weight:.heavy)).foregroundStyle(BaseUnit.ink)
    .padding(.horizontal,hub.compact ? 14 : 22).accessibilityAddTraits(.isHeader)
   fridayMemoryPage
  }
 }
}
