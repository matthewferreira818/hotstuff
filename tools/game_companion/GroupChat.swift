import SwiftUI
import AppKit

// The group chat (Matthew, 2026-12-10: "a new chat tab in the helm for the 4 of us"). PRIVATE and LOCAL ONLY:
// one file on this Mac, ~/Claude/friday-private/helm-group-chat/chat.jsonl, one JSON line per message:
//   {"at":"2026-12-10T08:00:00Z","from":"Matthew","text":"hi"}
// Who is in the chat is read from members.txt in the same folder (one name per line), so this public code never names them.
// Matthew writes from this tab. The other members are Claude chats on this Mac: they add lines with that folder's say.sh and
// watch the file. Nothing here goes online: no GitHub, no room, no network. Messages are never sent anywhere else.

struct GroupLine: Identifiable, Equatable {
 let id: Int
 let at: Date?
 let from: String
 let text: String
}

@MainActor final class GroupChatHub: ObservableObject {
 static let shared = GroupChatHub()
 static let me = "Matthew"

 @Published var lines: [GroupLine] = []
 @Published var members: [String] = []
 @Published var draft = ""
 @Published var problem = ""
 @Published var loaded = false
 private var timer: Timer?
 private var lastStamp = ""

 static var folder: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Claude/friday-private/helm-group-chat",isDirectory:true) }
 static var file: URL { folder.appendingPathComponent("chat.jsonl") }
 static var membersFile: URL { folder.appendingPathComponent("members.txt") }

 static func parseDate(_ s: String) -> Date? {
  let f = ISO8601DateFormatter()
  if let d = f.date(from:s) { return d }
  f.formatOptions = [.withInternetDateTime,.withFractionalSeconds]
  return f.date(from:s)
 }

 // Checks the file every 2 seconds while the tab is open; reads it again only when its size or time changed.
 func start() {
  load()
  guard timer == nil else { return }
  timer = Timer.scheduledTimer(withTimeInterval:2,repeats:true) { [weak self] _ in Task { @MainActor in self?.load() } }
 }

 func stop() { timer?.invalidate(); timer = nil }

 func load() {
  if let text = try? String(contentsOf:Self.membersFile,encoding:.utf8) {
   let names = text.split(separator:"\n").map { $0.trimmingCharacters(in:.whitespaces) }.filter { !$0.isEmpty && !$0.hasPrefix("#") }
   if names != members { members = names }
  }
  let attrs = try? FileManager.default.attributesOfItem(atPath:Self.file.path)
  let stamp = "\((attrs?[.size] as? NSNumber)?.int64Value ?? -1)-\((attrs?[.modificationDate] as? Date)?.timeIntervalSince1970 ?? 0)"
  if stamp == lastStamp { loaded = true; return }
  lastStamp = stamp
  guard let text = try? String(contentsOf:Self.file,encoding:.utf8) else { lines = []; loaded = true; return }
  var out: [GroupLine] = []
  for (i,raw) in text.split(separator:"\n",omittingEmptySubsequences:true).enumerated() {
   guard let data = raw.data(using:.utf8),
         let obj = try? JSONSerialization.jsonObject(with:data) as? [String:Any],
         let from = obj["from"] as? String, let body = obj["text"] as? String else { continue }
   out.append(GroupLine(id:i,at:(obj["at"] as? String).flatMap(Self.parseDate),from:from,text:body))
  }
  lines = Array(out.suffix(300))
  loaded = true
 }

 func send() {
  let text = draft.trimmingCharacters(in:.whitespacesAndNewlines)
  guard !text.isEmpty else { return }
  let fm = FileManager.default
  do {
   if !fm.fileExists(atPath:Self.folder.path) {
    try fm.createDirectory(at:Self.folder,withIntermediateDirectories:true,attributes:[.posixPermissions:0o700])
   }
   let obj: [String:Any] = ["at":ISO8601DateFormatter().string(from:Date()),"from":Self.me,"text":text]
   var data = try JSONSerialization.data(withJSONObject:obj,options:[.sortedKeys])
   data.append(0x0A)
   if !fm.fileExists(atPath:Self.file.path) { fm.createFile(atPath:Self.file.path,contents:nil,attributes:[.posixPermissions:0o600]) }
   let handle = try FileHandle(forWritingTo:Self.file)
   defer { try? handle.close() }
   try handle.seekToEnd()
   try handle.write(contentsOf:data)
   draft = ""
   problem = ""
   lastStamp = ""
   load()
  } catch {
   problem = "Couldn't save your message (\(error.localizedDescription)). Nothing was sent."
  }
 }

 static func color(_ name: String) -> Color {
  if name == me { return HubTheme.green }
  if name == "Friday" { return RedFront.red }
  return CrewChatData.botColor(name)
 }

 static func time(_ d: Date?) -> String {
  guard let d else { return "" }
  let f = DateFormatter()
  f.dateFormat = Calendar.current.isDateInToday(d) ? "h:mm a" : "MMM d, h:mm a"
  return f.string(from:d)
 }
}

struct GroupChatPage: View {
 @ObservedObject var chat = GroupChatHub.shared
 @FocusState private var typing: Bool

 var body: some View {
  VStack(alignment:.leading,spacing:10) {
   VStack(alignment:.leading,spacing:3) {
    Text("Group chat").font(.system(size:18,weight:.semibold)).foregroundStyle(.white)
    Text(chat.members.isEmpty ? "No members set up yet" : chat.members.joined(separator:" · "))
     .font(.system(size:12.5)).foregroundStyle(Color.white.opacity(0.6))
    Label("Private: saved on this Mac only, never online",systemImage:"lock.fill")
     .font(.system(size:11.5)).foregroundStyle(Color.white.opacity(0.45))
   }
   ScrollViewReader { proxy in
    ScrollView {
     LazyVStack(alignment:.leading,spacing:10) {
      if !chat.loaded {
       Text("Loading…").foregroundStyle(Color.white.opacity(0.5))
      } else if chat.lines.isEmpty {
       Text("No messages yet. Say hi.").foregroundStyle(Color.white.opacity(0.5)).padding(.vertical,20)
      }
      ForEach(chat.lines) { line in bubble(line).id(line.id) }
     }
     .padding(.vertical,6)
    }
    .scrollIndicators(.visible)
    .onAppear { if let last = chat.lines.last { proxy.scrollTo(last.id,anchor:.bottom) } }
    .onChange(of:chat.lines.last?.id) { _,id in if let id { withAnimation { proxy.scrollTo(id,anchor:.bottom) } } }
   }
   .frame(maxHeight:.infinity)
   if !chat.problem.isEmpty { Text(chat.problem).font(.system(size:12)).foregroundStyle(.orange) }
   HStack(spacing:8) {
    TextField("Message the group…",text:$chat.draft,axis:.vertical)
     .textFieldStyle(.plain).lineLimit(1...5).focused($typing)
     .padding(.horizontal,12).padding(.vertical,9)
     .background(Color.white.opacity(0.08),in:RoundedRectangle(cornerRadius:10))
     .onSubmit { chat.send() }
    Button { chat.send(); typing = true } label: { Label("Send",systemImage:"paperplane.fill") }
     .buttonStyle(PillButtonStyle())
     .disabled(chat.draft.trimmingCharacters(in:.whitespacesAndNewlines).isEmpty)
     .keyboardShortcut(.return,modifiers:.command)
     .help("Send to the group (Command-Return)")
   }
  }
  .onAppear { chat.start() }
  .onDisappear { chat.stop() }
 }

 func bubble(_ line: GroupLine) -> some View {
  let mine = line.from == GroupChatHub.me
  return HStack {
   if mine { Spacer(minLength:60) }
   VStack(alignment:mine ? .trailing : .leading,spacing:4) {
    HStack(spacing:6) {
     Text(line.from).font(.system(size:12,weight:.semibold)).foregroundStyle(GroupChatHub.color(line.from))
     Text(GroupChatHub.time(line.at)).font(.system(size:11)).foregroundStyle(Color.white.opacity(0.4))
    }
    Text(line.text).font(.system(size:14)).foregroundStyle(.white).textSelection(.enabled)
     .multilineTextAlignment(mine ? .trailing : .leading)
     .padding(.horizontal,12).padding(.vertical,8)
     .background(GroupChatHub.color(line.from).opacity(mine ? 0.22 : 0.14),in:RoundedRectangle(cornerRadius:12))
   }
   if !mine { Spacer(minLength:60) }
  }
 }
}
