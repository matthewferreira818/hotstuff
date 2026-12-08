import SwiftUI
import AppKit
import LocalAuthentication

// The locked pad (2026-12-08, Matthew: "we need a tab for [her], thats locked"). A private project of Matthew's gets its own pad.
// This public code never names it: the pad's label and the folder it watches come from ~/Claude/friday-private/helm-pad.json
// (folder 700, file 600, on his Mac only). With no such file the pad stays taped "reserved", exactly as before.
// Opening it needs Touch ID or the Mac's password (macOS asks; The Helm never sees or stores it). It locks again as soon as he
// leaves the room, switches to another app, the Mac or its screen sleeps, or Friday's voice starts (voice shares the whole screen
// with Google), and it won't open while voice is on (New beginning's review, 2026-12-08). Inside: read-only facts from files in that private folder (newest checkpoint, the last lines
// of the newest log). Nothing here runs, trains, sends or deletes anything.
struct PrivatePadConfig: Decodable {
 let name: String
 let folder: String

 static var fileURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private/helm-pad.json") }
 static func load() -> PrivatePadConfig? {
  guard let data = try? Data(contentsOf:fileURL), let config = try? JSONDecoder().decode(PrivatePadConfig.self,from:data),
        !config.name.trimmingCharacters(in:.whitespaces).isEmpty else { return nil }
  return config
 }
 var folderURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private",isDirectory:true).appendingPathComponent(folder,isDirectory:true) }
 var title: String { name.prefix(1).uppercased() + name.dropFirst() }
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
  // Lock on: another app in front, Mac asleep, screen asleep or locked, fast user switch.
  let app = NotificationCenter.default
  let ws = NSWorkspace.shared.notificationCenter
  watchers.append(app.addObserver(forName:NSApplication.didResignActiveNotification,object:nil,queue:.main) { [weak self] _ in Task { @MainActor in self?.lock() } })
  for name in [NSWorkspace.willSleepNotification,NSWorkspace.screensDidSleepNotification,NSWorkspace.sessionDidResignActiveNotification] {
   watchers.append(ws.addObserver(forName:name,object:nil,queue:.main) { [weak self] _ in Task { @MainActor in self?.lock() } })
  }
 }
 @Published var config = PrivatePadConfig.load()
 @Published var open = false          // the room is on the screen
 @Published var unlocked = false
 @Published var status = PrivatePadStatus()
 @Published var note = ""

 // File reads happen off the main thread, so the window never waits on the disk.
 func reload() {
  config = PrivatePadConfig.load()
  guard let folder = config?.folderURL else { return }
  Task.detached(priority:.userInitiated) {
   let fresh = PrivatePadStatus.read(folder)
   await MainActor.run { self.status = fresh }
  }
 }

 func tap(voiceOn: Bool) {
  config = PrivatePadConfig.load()
  guard config != nil else { return }
  if voiceOn { lock(); note = "Locked while Friday's voice is on: voice shares your screen with Google."; return }
  reload()
  if unlocked { open = true; return }
  let context = LAContext()
  var error: NSError?
  guard context.canEvaluatePolicy(.deviceOwnerAuthentication,error:&error) else { note = "This Mac can't ask for Touch ID or the password right now."; return }
  context.evaluatePolicy(.deviceOwnerAuthentication,localizedReason:"open your private pad") { ok,_ in
   DispatchQueue.main.async {
    if ok { self.unlocked = true; self.open = true; self.note = "" } else { self.note = "Still locked." }
   }
  }
 }

 func lock() { unlocked = false; open = false }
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
  let brief: String = {
   guard let point = s.checkpoint else { return "Not live yet. No saved training found in her folder." }
   return "Not live yet. Her newest save is from \(crewChatTime(point.at)) (\(bytes))."
  }()
  return baseRoom("\(title)'s office",brief:brief,action:("Lock",{ model.lock() }),
                  more:[("open her folder",{ if let c = model.config { NSWorkspace.shared.open(c.folderURL) } }),("refresh",{ model.reload() })]) {
   HStack(alignment:.top,spacing:10) {
    baseTile("training",s.progress ?? "no log yet",(s.logAt.map { "log updated \(crewChatTime($0))" } ?? "no log in her folder") + " · on this Mac")
    baseTile("saves",String(s.checkpoints),s.checkpoint.map { "newest: \($0.name)" } ?? "none yet")
   }
   if !model.note.isEmpty {
    Text(model.note).font(.system(size:12)).foregroundStyle(HubTheme.amber)
   }
   if let sample = s.sample {
    baseThing {
     Text("she last wrote (practice text)").font(.system(size:11.5,design:.monospaced)).foregroundStyle(BaseUnit.sub)
     Text(sample).font(.system(size:14)).foregroundStyle(BaseUnit.ink).lineLimit(4).fixedSize(horizontal:false,vertical:true)
    }
   }
   baseThing {
    Text("\(model.config?.name.lowercased() ?? "her")> not live yet").font(.system(size:13,design:.monospaced)).foregroundStyle(BaseUnit.sub)
    Text("Her chat opens here once her training is done. Locks again when you leave this room.").font(.system(size:11.5)).foregroundStyle(BaseUnit.sub)
   }
  }
  .onAppear { model.reload() }
 }
}
