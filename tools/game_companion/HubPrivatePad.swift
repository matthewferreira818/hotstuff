import SwiftUI
import AppKit
import LocalAuthentication

// The locked pad (2026-12-08, Matthew: "we need a tab for [her], thats locked"). A private project of Matthew's gets its own pad.
// This public code never names it: the pad's label and the folder it watches come from ~/Claude/friday-private/helm-pad.json
// (folder 700, file 600, on his Mac only). With no such file the pad stays taped "reserved", exactly as before.
// Opening it needs Touch ID or the Mac's password (macOS asks; The Helm never sees or stores it). It locks again as soon as he
// leaves the room, switches to another app, the Mac or its screen sleeps, or Friday's voice starts (voice shares the whole screen
// with Google), and it won't open while voice is on (New beginning's review, 2026-12-08). Inside: read-only facts from files in that private folder (newest checkpoint, the last lines
// of the newest log). Nothing here runs, trains or deletes anything.
// The chat (Matthew, 2026-12-08: "lets start [her] area in the helm"): when helm-pad.json names a model, the room has a chat with it.
// It only talks to Ollama on this Mac (127.0.0.1), never the internet. Messages live in memory only: nothing is written to disk,
// logged or sent anywhere, and the whole chat is wiped the moment the pad locks.
struct PrivatePadConfig: Decodable {
 let name: String
 let folder: String
 let model: String?      // the local model to talk to (Ollama on this Mac). Missing = no chat yet, the pad shows training facts only.
 // Accounts she may use one day (Matthew, 2026-12-08: "add a accounts area, so she can eventually post"). Names and status only:
 // a password, key or token is NEVER stored here. Connecting one is Matthew's own step, outside this file.
 let accounts: [PadAccount]?
 // Optional helper script (path under the home folder). Each line you send goes to it first; it answers with JSON
 // {"handled": true|false, "reply": "..."}. Handled = the reply is shown and the model is not asked. The script holds a short,
 // fixed list of safe Mac actions (open an app, find a file...): the code decides, never the model. Missing = chat only.
 let helper: String?
 // Optional second desk, shown beside the chat in the same locked room (Matthew, 2026-12-08: "beside"). It is read-only:
 // a helper that rates news headlines writes a daily notebook in its folder, and the desk shows the newest day. No chat.
 let desk: PadDesk?

 static var fileURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private/helm-pad.json") }
 static func load() -> PrivatePadConfig? {
  guard let data = try? Data(contentsOf:fileURL), let config = try? JSONDecoder().decode(PrivatePadConfig.self,from:data),
        !config.name.trimmingCharacters(in:.whitespaces).isEmpty else { return nil }
  return config
 }
 var folderURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private",isDirectory:true).appendingPathComponent(folder,isDirectory:true) }
 var title: String { name.prefix(1).uppercased() + name.dropFirst() }
}

struct PadDesk: Decodable {
 let name: String
 let folder: String        // under the private folder, like `folder` above
 let note: String?         // one line you want shown, e.g. the latest test result
 let schedule: String?     // plain words, e.g. "weekdays 4:30 PM"
 var folderURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private",isDirectory:true).appendingPathComponent(folder,isDirectory:true) }
 var title: String { name.prefix(1).uppercased() + name.dropFirst() }
}

// One rating from the desk's notebook (one JSON object per line). Unknown fields are ignored.
struct DeskRating: Decodable, Identifiable {
 let kind: String?         // "buy" (a robot bought it today) or "watch"
 let symbol: String
 let mood: String          // positive / negative / neutral
 let headline: String?
 let robot: String?
 var id: String { (kind ?? "") + symbol + (robot ?? "") + (headline ?? "") }
}

struct PadDeskStatus {
 var day: String?           // the notebook file's date, "2026-12-09"
 var at: Date?
 var ratings: [DeskRating] = []
 var days = 0

 // The newest notebook/YYYY-MM-DD.jsonl in the desk's folder. At most the last 256 KB of it is read.
 static func read(_ folder: URL) -> PadDeskStatus {
  var status = PadDeskStatus()
  let book = folder.appendingPathComponent("notebook",isDirectory:true)
  let files = ((try? FileManager.default.contentsOfDirectory(at:book,includingPropertiesForKeys:[.contentModificationDateKey],options:[.skipsHiddenFiles])) ?? [])
   .filter { $0.pathExtension == "jsonl" }.sorted { $0.lastPathComponent < $1.lastPathComponent }
  status.days = files.count
  guard let newest = files.last, let text = PrivatePadStatus.tail(newest,bytes:262_144) else { return status }
  status.day = newest.deletingPathExtension().lastPathComponent
  status.at = (try? newest.resourceValues(forKeys:[.contentModificationDateKey]))?.contentModificationDate
  let decoder = JSONDecoder()
  status.ratings = text.split(separator:"\n").compactMap { try? decoder.decode(DeskRating.self,from:Data($0.utf8)) }
  return status
 }
}

struct PadAccount: Decodable, Identifiable {
 let name: String          // e.g. "TikTok"
 let handle: String?       // e.g. "@someone" (public name only)
 let status: String?       // e.g. "not connected", "read only", "can post"
 var id: String { name + (handle ?? "") }
}

struct PrivatePadStatus {
 var checkpoint: (name: String,at: Date,bytes: Int)?
 var checkpoints = 0
 var progress: String?      // the newest "step N | loss X | H h" line
 var sample: String?        // the newest "she writes:" / "writes:" line
 var logAt: Date?

 static func read(_ folder: URL) -> PrivatePadStatus {
  var status = PrivatePadStatus()
  let fm = FileManager.default
  let keys: [URLResourceKey] = [.contentModificationDateKey,.fileSizeKey]
  let files = (try? fm.contentsOfDirectory(at:folder,includingPropertiesForKeys:keys,options:[.skipsHiddenFiles])) ?? []
  func info(_ url: URL) -> (Date,Int) {
   let v = try? url.resourceValues(forKeys:Set(keys))
   return (v?.contentModificationDate ?? .distantPast,v?.fileSize ?? 0)
  }
  let points = files.filter { $0.pathExtension == "pt" }
  status.checkpoints = points.count
  if let newest = points.max(by:{ info($0).0 < info($1).0 }) { let i = info(newest); status.checkpoint = (newest.lastPathComponent,i.0,i.1) }
  if let log = files.filter({ $0.pathExtension == "log" }).max(by:{ info($0).0 < info($1).0 }),
     let text = tail(log) {
   status.logAt = info(log).0
   let lines = text.components(separatedBy:"\n").map { $0.trimmingCharacters(in:.whitespaces) }.filter { !$0.isEmpty }
   status.progress = lines.last { $0.contains("step") && $0.contains("loss") }?.trimmingCharacters(in:CharacterSet(charactersIn:"- "))
   if let line = lines.last(where:{ $0.contains("writes:") }), let cut = line.range(of:"writes:") {
    status.sample = String(line[cut.upperBound...]).trimmingCharacters(in:.whitespaces)
   }
  }
  return status
 }

 // Only the last 64 KB of a log, so a huge file can't stall anything.
 static func tail(_ url: URL,bytes: UInt64 = 65_536) -> String? {
  guard let handle = try? FileHandle(forReadingFrom:url) else { return nil }
  defer { try? handle.close() }
  let size = (try? handle.seekToEnd()) ?? 0
  try? handle.seek(toOffset:size > bytes ? size - bytes : 0)
  guard let data = try? handle.readToEnd() else { return nil }
  return String(decoding:data,as:UTF8.self)
 }
}

@MainActor final class PrivatePadModel: ObservableObject {
 static let shared = PrivatePadModel()
 private var watchers: [NSObjectProtocol] = []

 init() {
  // Matthew, 2026-12-08: ask for Touch ID only when the app first opens or he presses Lock. So these only HIDE the room
  // (it stays unlocked): another app in front, Mac asleep, screen asleep or locked, fast user switch.
  let app = NotificationCenter.default
  let ws = NSWorkspace.shared.notificationCenter
  watchers.append(app.addObserver(forName:NSApplication.didResignActiveNotification,object:nil,queue:.main) { [weak self] _ in Task { @MainActor in self?.close() } })
  for name in [NSWorkspace.willSleepNotification,NSWorkspace.screensDidSleepNotification,NSWorkspace.sessionDidResignActiveNotification] {
   watchers.append(ws.addObserver(forName:name,object:nil,queue:.main) { [weak self] _ in Task { @MainActor in self?.close() } })
  }
 }
 @Published var config = PrivatePadConfig.load()
 @Published var open = false          // the room is on the screen
 @Published var unlocked = false
 @Published var status = PrivatePadStatus()
 @Published var desk = PadDeskStatus()
 @Published var note = ""
 @Published var lines: [PadLine] = []   // on screen only while unlocked; kept in her private folder on this Mac (Matthew, 2026-12-08)
 @Published var draft = ""
 @Published var thinking = false
 // The pad orb shows "speaking" for a moment after a reply arrives, longer for longer replies.
 @Published var speakingUntil = Date.distantPast

 // File reads happen off the main thread, so the window never waits on the disk.
 func reload() {
  config = PrivatePadConfig.load()
  guard let folder = config?.folderURL else { return }
  let deskFolder = config?.desk?.folderURL
  Task.detached(priority:.userInitiated) {
   let fresh = PrivatePadStatus.read(folder)
   let freshDesk = deskFolder.map { PadDeskStatus.read($0) } ?? PadDeskStatus()
   await MainActor.run { self.status = fresh; self.desk = freshDesk }
  }
 }

 func tap(voiceOn: Bool) {
  config = PrivatePadConfig.load()
  guard config != nil else { return }
  if voiceOn { close(); note = "Hidden while Friday's voice is on: voice shares your screen with Google."; return }
  reload()
  if unlocked { open = true; return }
  let context = LAContext()
  var error: NSError?
  guard context.canEvaluatePolicy(.deviceOwnerAuthentication,error:&error) else { note = "This Mac can't ask for Touch ID or the password right now."; return }
  context.evaluatePolicy(.deviceOwnerAuthentication,localizedReason:"open your private pad") { ok,_ in
   DispatchQueue.main.async {
    if ok { self.unlocked = true; self.open = true; self.note = ""; self.loadHistory() } else { self.note = "Still locked." }
   }
  }
 }

 // The chat is saved ONLY on this Mac, in her private folder (folder 700, file 600), never in the repo, the cloud or the crew.
 // Its name says it is not training data: Claude-made text never goes into her lessons.
 var historyURL: URL? { config?.folderURL.appendingPathComponent("chat-history (not for training).json") }

 func loadHistory() {
  guard let url = historyURL else { return }
  Task.detached(priority:.userInitiated) {
   let saved = (try? JSONDecoder().decode([PadLine].self,from:Data(contentsOf:url))) ?? []
   await MainActor.run { if self.unlocked && self.lines.isEmpty { self.lines = saved } }
  }
 }

 func saveHistory() {
  guard let url = historyURL, let data = try? JSONEncoder().encode(lines) else { return }
  Task.detached(priority:.utility) {
   try? data.write(to:url,options:[.atomic,.completeFileProtection])
   try? FileManager.default.setAttributes([.posixPermissions:0o600],ofItemAtPath:url.path)
  }
 }

 // Lock: only the Lock button (and quitting the app). Asks for Touch ID again next time.
 func lock() { unlocked = false; open = false; lines = []; draft = ""; thinking = false; speakingUntil = .distantPast }
 // Close: the room leaves the screen but stays unlocked, so coming back needs no Touch ID.
 func close() { open = false }

 func send() {
  let said = draft.trimmingCharacters(in:.whitespacesAndNewlines)
  guard unlocked, !thinking, !said.isEmpty, let model = config?.model, !model.isEmpty else { return }
  draft = ""; thinking = true
  lines.append(PadLine(mine:true,text:said))
  saveHistory()
  Task {
   let helper = self.config?.helper
   let done = await PrivatePadModel.helperReply(helper,line:said)
   let reply: String
   if let done { reply = done } else { reply = await PrivatePadModel.ask(model:model,prompt:said) }
   await MainActor.run {
    guard self.unlocked else { return }   // locked while she was thinking: drop it, don't show it later
    self.lines.append(PadLine(mine:false,text:reply)); self.thinking = false; self.saveHistory(); self.speakingUntil = Date().addingTimeInterval(min(8,max(2,Double(reply.count) * 0.05)))
   }
  }
 }

 // The helper script, if helm-pad.json names one. It is run directly (no shell), with the line as one argument, and only when
 // the file is a plain file of yours that nobody else can write. Nil = not handled, so the line goes to the model.
 nonisolated static func helperReply(_ helper: String?,line: String) async -> String? {
  guard let helper, !helper.isEmpty, !helper.contains("..") else { return nil }
  let url = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent(helper)
  guard let attrs = try? FileManager.default.attributesOfItem(atPath:url.path),
        attrs[.type] as? FileAttributeType == .typeRegular,
        (attrs[.ownerAccountID] as? NSNumber)?.uint32Value == getuid(),
        let mode = (attrs[.posixPermissions] as? NSNumber)?.intValue, mode & 0o022 == 0 else { return nil }
  return await withCheckedContinuation { (done: CheckedContinuation<String?,Never>) in
   DispatchQueue.global(qos:.userInitiated).async {
    let task = Process()
    task.executableURL = URL(fileURLWithPath:"/usr/bin/python3")
    task.arguments = ["-I",url.path,line]
    let out = Pipe()
    task.standardOutput = out; task.standardError = FileHandle.nullDevice; task.standardInput = FileHandle.nullDevice
    guard (try? task.run()) != nil else { done.resume(returning:nil); return }
    let killer = DispatchWorkItem { if task.isRunning { task.terminate() } }
    DispatchQueue.global().asyncAfter(deadline:.now() + 75,execute:killer)
    let data = out.fileHandleForReading.readDataToEndOfFile()
    task.waitUntilExit(); killer.cancel()
    guard let json = try? JSONSerialization.jsonObject(with:data) as? [String: Any], json["handled"] as? Bool == true,
          let reply = json["reply"] as? String, !reply.isEmpty else { done.resume(returning:nil); return }
    done.resume(returning:String(reply.prefix(1200)))
   }
  }
 }

 // One question to the local model. An ephemeral session: no cookies, no cache, nothing on disk.
 nonisolated static func ask(model: String,prompt: String) async -> String {
  guard let url = URL(string:"http://127.0.0.1:11434/api/generate") else { return "..." }
  var req = URLRequest(url:url,timeoutInterval:120)
  req.httpMethod = "POST"
  req.setValue("application/json",forHTTPHeaderField:"Content-Type")
  let body: [String: Any] = ["model":model,"prompt":prompt,"stream":false,"keep_alive":"5m","options":["num_predict":60]]
  req.httpBody = try? JSONSerialization.data(withJSONObject:body)
  let session = URLSession(configuration:.ephemeral)
  defer { session.finishTasksAndInvalidate() }
  guard let (data,_) = try? await session.data(for:req),
        let json = try? JSONSerialization.jsonObject(with:data) as? [String: Any] else { return "(I can't wake up: open the Ollama app.)" }
  let text = (json["response"] as? String ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
  return text.isEmpty ? "..." : text
 }
}

struct PadLine: Identifiable, Codable {
 var id = UUID()
 let mine: Bool
 let text: String
 var at = Date()
}

extension CompanionInterfaceView {
 // Matthew, 2026-12-08: the pad is called "key", with the lock, so her name never shows on the pads.
 var privatePadLabel: String? { privatePad.config == nil ? nil : "key" }

 var basePrivatePad: some View {
  let model = privatePad
  let on = model.open
  return Button { model.tap(voiceOn:live.running || c.listening) } label: {
   VStack(alignment:.leading,spacing:0) {
    HStack {
     Text("⌘7").font(.system(size:10,design:.monospaced)).foregroundStyle(on ? Color.white.opacity(0.8) : BaseUnit.sub)
     Spacer()
     Image(systemName:model.unlocked ? "lock.open.fill" : "lock.fill").font(.system(size:13,weight:.semibold))
    }
    Spacer(minLength:6)
    Text(privatePadLabel ?? "").font(.system(size:14,weight:.bold))
   }
   .foregroundStyle(on ? Color.white : BaseUnit.keyInk)
   .padding(10)
   .frame(maxWidth:.infinity,minHeight:basePadHeight,maxHeight:basePadHeight)
   .background(RoundedRectangle(cornerRadius:12).fill(on ? BaseUnit.orange : BaseUnit.key))
   .overlay(RoundedRectangle(cornerRadius:12).stroke(on ? BaseUnit.orangeDeep : BaseUnit.bodyLo,lineWidth:1.5))
   .shadow(color:.black.opacity(0.45),radius:2,y:2)
   .contentShape(RoundedRectangle(cornerRadius:12))
  }
  .buttonStyle(.plain)
  .keyboardShortcut("7",modifiers:.command)
  .accessibilityLabel("Key, locked pad")
  .help("Locked. Opens with Touch ID or your Mac's password (Command-7)")
 }

 var basePrivateRoom: some View {
  let model = privatePad
  let title = model.config?.title ?? "Private"
  let s = model.status
  let bytes = s.checkpoint.map { ByteCountFormatter.string(fromByteCount:Int64($0.bytes),countStyle:.file) } ?? ""
  let live = !(model.config?.model ?? "").isEmpty
  let brief: String = {
   if live { return "She's here, on this Mac only. Your chat is saved only on this Mac, in her private folder, and hidden when this locks." }
   guard let point = s.checkpoint else { return "Not live yet. No saved training found in her folder." }
   return "Not live yet. Her newest save is from \(crewChatTime(point.at)) (\(bytes))."
  }()
  return baseRoom("\(title)'s office",brief:brief,action:("Lock",{ model.lock() }),
                  more:[("open her folder",{ if let c = model.config { NSWorkspace.shared.open(c.folderURL) } }),("refresh",{ model.reload() })],wide:true) {
   if !live || s.progress != nil {   // once she is live, "training: no log yet" is only noise
    HStack(alignment:.top,spacing:10) {
     baseTile("training",s.progress ?? "no log yet",(s.logAt.map { "log updated \(crewChatTime($0))" } ?? "no log in her folder") + " · on this Mac")
     baseTile("saves",String(s.checkpoints),s.checkpoint.map { "newest: \($0.name)" } ?? "none yet")
    }
   }
   privatePadAccounts
   if !model.note.isEmpty {
    Text(model.note).font(.system(size:12)).foregroundStyle(HubTheme.amber)
   }
   if let sample = s.sample {
    baseThing {
     Text("she last wrote (practice text)").font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
     Text(sample).font(.system(size:14)).foregroundStyle(BaseUnit.ink).lineLimit(4).fixedSize(horizontal:false,vertical:true)
    }
   }
   let chat = Group {
    if live { privatePadChat } else {
     baseThing {
      Text("\(model.config?.name.lowercased() ?? "her")> not live yet").font(.system(size:13,design:.monospaced)).foregroundStyle(BaseUnit.sub)
      Text("Her chat opens here once her training is done. Stays unlocked until you press Lock or quit the app.").font(.system(size:11.5)).foregroundStyle(BaseUnit.sub)
     }
    }
   }
   if let desk = model.config?.desk {
    if hub.compact { chat; privatePadDesk(desk) }
    else { HStack(alignment:.top,spacing:10) { chat; privatePadDesk(desk).frame(width:360) } }
   } else { chat }
  }
  .onAppear { model.reload() }
 }

 // Her accounts: what she could post to one day, and whether it's connected. Read from the private config; no secrets ever.
 var privatePadAccounts: some View {
  let list = privatePad.config?.accounts ?? []
  return baseThing {
   HStack {
    Text("accounts").font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
    Spacer()
    Text("posting: off").font(.system(size:11,weight:.semibold,design:.monospaced)).foregroundStyle(BaseUnit.sub)
   }
   if list.isEmpty {
    Text("None yet. When she's ready to post, her accounts show up here. Passwords are never kept here; you connect each one yourself.")
     .font(.system(size:13)).foregroundStyle(BaseUnit.sub).fixedSize(horizontal:false,vertical:true)
   } else {
    ForEach(list) { a in
     HStack(spacing:10) {
      Text(a.name).font(.system(size:14,weight:.semibold)).foregroundStyle(BaseUnit.ink)
      if let h = a.handle { Text(h).font(.system(size:13)).foregroundStyle(BaseUnit.sub) }
      Spacer()
      Text(a.status ?? "not connected").font(.system(size:12,design:.monospaced))
       .foregroundStyle((a.status ?? "").contains("post") ? BaseUnit.orange : BaseUnit.sub)
     }
    }
   }
  }
 }

 // The second desk: read-only. The newest day of headline ratings, robot buys first, then the bad-news ones.
 func privatePadDesk(_ desk: PadDesk) -> some View {
  let d = privatePad.desk
  let count: (String) -> Int = { mood in d.ratings.filter { $0.mood == mood }.count }
  let buys = d.ratings.filter { $0.kind == "buy" }
  let bad = d.ratings.filter { $0.kind != "buy" && $0.mood == "negative" }
  let tint: (String) -> Color = { $0 == "negative" ? BaseUnit.orange : ($0 == "positive" ? BaseUnit.ink : BaseUnit.sub) }
  func row(_ r: DeskRating,_ lead: String) -> some View {
   VStack(alignment:.leading,spacing:2) {
    HStack(spacing:8) {
     Text(lead).font(.system(size:13,weight:.semibold,design:.monospaced)).foregroundStyle(BaseUnit.ink)
     Spacer()
     Text(r.mood).font(.system(size:12,weight:.semibold,design:.monospaced)).foregroundStyle(tint(r.mood))
    }
    if let h = r.headline { Text(h).font(.system(size:12)).foregroundStyle(BaseUnit.sub).lineLimit(2).fixedSize(horizontal:false,vertical:true) }
   }
  }
  return VStack(alignment:.leading,spacing:10) {
   baseThing {
    HStack {
     Text("\(desk.title)'s desk").font(.system(size:15,weight:.heavy)).foregroundStyle(BaseUnit.ink)
     Spacer()
     Text("reads news · never trades").font(.system(size:11,design:.monospaced)).foregroundStyle(BaseUnit.sub)
    }
    if d.ratings.isEmpty {
     Text("No ratings yet." + (desk.schedule.map { " Runs \($0), with the Mac awake." } ?? ""))
      .font(.system(size:13)).foregroundStyle(BaseUnit.sub).fixedSize(horizontal:false,vertical:true)
    } else {
     Text("\(d.ratings.count) headlines rated" + (d.day.map { " · \($0)" } ?? "")).font(.system(size:13)).foregroundStyle(BaseUnit.ink)
     Text("\(count("negative")) bad · \(count("neutral")) neutral · \(count("positive")) good" + (d.at.map { " · ran \(crewChatTime($0))" } ?? ""))
      .font(.system(size:12,design:.monospaced)).foregroundStyle(BaseUnit.sub)
     if d.days > 1 { Text("\(d.days) days in the notebook").font(.system(size:11.5)).foregroundStyle(BaseUnit.sub) }
    }
    if let note = desk.note { Text(note).font(.system(size:12)).foregroundStyle(BaseUnit.sub).fixedSize(horizontal:false,vertical:true) }
    HStack(spacing:8) { baseSmallButton("open folder") { NSWorkspace.shared.open(desk.folderURL) } }.padding(.top,2)
   }
   if !d.ratings.isEmpty {
    baseThing {
     Text("today's robot buys").font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
     if buys.isEmpty { Text("None today.").font(.system(size:13)).foregroundStyle(BaseUnit.sub) }
     ForEach(buys) { r in row(r,"\(r.symbol)" + (r.robot.map { " · \($0)" } ?? "")) }
    }
    baseThing {
     Text("bad news on the watchlist").font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
     if bad.isEmpty { Text("None today.").font(.system(size:13)).foregroundStyle(BaseUnit.sub) }
     ForEach(bad.prefix(8)) { r in row(r,r.symbol) }
     if bad.count > 8 { Text("+\(bad.count - 8) more in the folder").font(.system(size:11.5)).foregroundStyle(BaseUnit.sub) }
    }
   }
  }
 }

 var privatePadChat: some View {
  let model = privatePad
  let who = model.config?.name.lowercased() ?? "her"
  return baseThing {
   PadOrb(state:model.thinking ? .thinking : (model.speakingUntil > Date() ? .speaking : .idle),size:(hub.compact || model.config?.desk != nil) ? 120 : 200)   // smaller when the desk shares the row, so the chat lines get the room
    .frame(maxWidth:.infinity)
   if model.lines.isEmpty {
    Text("say hi. your chat stays on this Mac only.").font(.system(size:12.5)).foregroundStyle(BaseUnit.sub)
   }
   ForEach(model.lines) { line in
    HStack(alignment:.top,spacing:8) {
     Text(line.mine ? "you>" : "\(who)>").font(.system(size:13,weight:.semibold,design:.monospaced))
      .foregroundStyle(line.mine ? BaseUnit.sub : BaseUnit.orange).frame(width:62,alignment:.leading)
     Text(line.text).font(.system(size:14.5)).foregroundStyle(BaseUnit.ink).textSelection(.enabled)
      .fixedSize(horizontal:false,vertical:true)
    }
   }
   if model.thinking {
    Text("\(who)> ...").font(.system(size:13,design:.monospaced)).foregroundStyle(BaseUnit.sub)
   }
   HStack(spacing:8) {
    TextField("talk to \(who)",text:Binding(get:{ model.draft },set:{ model.draft = $0 }))
     .textFieldStyle(.plain).font(.system(size:14.5))
     .padding(.horizontal,12).frame(minHeight:36)
     .background(RoundedRectangle(cornerRadius:9).fill(BaseUnit.pad))
     .onSubmit { model.send() }
     .disabled(model.thinking)
    baseSmallButton("Send",primary:true) { model.send() }
   }
   .padding(.top,4)
  }
 }
}
