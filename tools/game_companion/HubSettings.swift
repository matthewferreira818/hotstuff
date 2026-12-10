import SwiftUI
import AppKit

// Settings, base unit style (2026-12-08, Matthew: "and a revamp of the setting please"). The old panel was three crowded tabs
// (Game / Conversation / Memory & topics) in the old crimson look. This one has four plain sections, one line of plain words under
// every switch, and the same dark hardware look as the rest of The Helm. Nothing was removed: "Advanced" opens the full old panel.
// Every control here is the same setting the old panel used (same storage), so nothing changes behind the scenes.
extension CompanionInterfaceView {
 static let settingsSections: [(id: String,title: String,icon: String)] = [
  ("voice","Friday's voice","waveform"),
  ("privacy","Privacy & safety","lock.shield"),
  ("look","Look","square.grid.4x3.fill"),
  ("advanced","Advanced","slider.horizontal.3"),
 ]

 @ViewBuilder var settingsSheet: some View {
  if hub.baseUnit && hub.settingsTab != "old" { baseSettingsPanel } else { panel.onDisappear { hub.settingsTab = "voice" } }
 }

 var baseSettingsPanel: some View {
  HStack(spacing:0) {
   VStack(alignment:.leading,spacing:6) {
    Text("settings").font(.system(size:20,weight:.heavy)).foregroundStyle(BaseUnit.ink).padding(.bottom,10)
    ForEach(Self.settingsSections,id:\.id) { section in
     let on = hub.settingsTab == section.id
     Button { hub.settingsTab = section.id } label: {
      HStack(spacing:10) {
       Image(systemName:section.icon).font(.system(size:13,weight:.semibold)).frame(width:18)
       Text(section.title).font(.system(size:14,weight:on ? .bold : .medium))
       Spacer(minLength:0)
      }
      .foregroundStyle(on ? Color.white : BaseUnit.ink)
      .padding(.horizontal,12).frame(minHeight:38)
      .background(RoundedRectangle(cornerRadius:10).fill(on ? BaseUnit.orange : Color.clear))
      .contentShape(Rectangle())
     }
     .buttonStyle(.plain).accessibilityAddTraits(on ? .isSelected : [])
    }
    Spacer()
    Button { c.showPanel = false } label: {
     Text("Done").font(.system(size:14,weight:.bold)).foregroundStyle(BaseUnit.ink)
      .frame(maxWidth:.infinity,minHeight:38).background(RoundedRectangle(cornerRadius:10).fill(BaseUnit.pad))
      .contentShape(RoundedRectangle(cornerRadius:10))
    }
    .buttonStyle(.plain).keyboardShortcut(.cancelAction)
   }
   .padding(18).frame(width:210)
   .background(BaseUnit.body)
   ScrollView {
    VStack(alignment:.leading,spacing:12) {
     switch hub.settingsTab {
     case "privacy": settingsPrivacy
     case "look": settingsLook
     case "advanced": settingsAdvanced
     default: settingsVoice
     }
    }
    .padding(22).frame(maxWidth:.infinity,alignment:.leading)
   }
   .scrollIndicators(.hidden)
   .background(BaseUnit.screen)
  }
  .frame(minWidth:620,idealWidth:700,minHeight:480,idealHeight:560)
  .preferredColorScheme(.dark)
  .tint(BaseUnit.orange)
 }

 // One setting: a title, one plain sentence, and its control on the right (or under it when it's wide).
 func settingRow<Control: View>(_ title: String,_ detail: String,wide: Bool = false,@ViewBuilder control: () -> Control) -> some View {
  VStack(alignment:.leading,spacing:8) {
   HStack(alignment:.center,spacing:14) {
    VStack(alignment:.leading,spacing:3) {
     Text(title).font(.system(size:14.5,weight:.semibold)).foregroundStyle(BaseUnit.ink)
     Text(detail).font(.system(size:12)).foregroundStyle(BaseUnit.sub).fixedSize(horizontal:false,vertical:true)
    }
    Spacer(minLength:8)
    if !wide { control() }
   }
   if wide { control() }
  }
  .padding(14).frame(maxWidth:.infinity,alignment:.leading)
  .background(RoundedRectangle(cornerRadius:12).fill(BaseUnit.bezel))
  .overlay(RoundedRectangle(cornerRadius:12).stroke(BaseUnit.bodyHi.opacity(0.7),lineWidth:1))
 }

 func settingsHeader(_ title: String,_ line: String) -> some View {
  VStack(alignment:.leading,spacing:4) {
   Text(title).font(.system(size:24,weight:.heavy)).foregroundStyle(BaseUnit.ink)
   Text(line).font(.system(size:13)).foregroundStyle(BaseUnit.sub)
  }
  .padding(.bottom,4)
 }

 // MARK: Friday's voice

 @ViewBuilder var settingsVoice: some View {
  settingsHeader("Friday's voice","How she talks and what she can see while she's on.")
  settingRow("Where her voice runs",c.tab == 0 ? "Google Live: quick and smart, but your mic and screen go to Google while she's on." : "On this Mac: private, slower, uses the model on your Mac.",wide:true) {
   Picker("",selection:$c.tab) { Text("Google Live").tag(0); Text("On this Mac").tag(1) }.pickerStyle(.segmented).labelsHidden().disabled(live.running || c.busy)
  }
  if c.tab == 0 {
   settingRow("Google key",live.hasKey ? "Saved on this Mac only." : "Needed for Google Live. Paste it in Advanced, or ask Friday to add it from your clipboard.") {
    Text(live.hasKey ? "saved" : "missing").font(.system(size:12,weight:.bold,design:.monospaced)).foregroundStyle(live.hasKey ? HubTheme.green : HubTheme.amber)
   }
   settingRow("Her voice","Which voice she speaks with.") {
    Picker("",selection:$live.voice) { ForEach(live.voices,id:\.self) { Text(live.voiceLabel($0)).tag($0) } }.labelsHidden().frame(maxWidth:200).disabled(live.running)
   }
   settingRow("What she sees",live.sees == 0 ? "All your screens go to Google while she's on, private windows too." : "Only the window you pick. Everything else stays private.",wide:true) {
    Picker("",selection:$live.sees) { Text("All my screens").tag(0); Text("Just one window").tag(1) }.pickerStyle(.segmented).labelsHidden().disabled(live.running)
   }
   settingRow("Speaks up on her own","Tells you what's waiting when she starts, and new messages for you, at most every 10 minutes.") {
    Toggle("",isOn:$live.speakUp).labelsHidden().toggleStyle(.switch)
   }
  } else {
   settingRow("Her voice","Which Mac voice she speaks with.") {
    Picker("",selection:$c.selectedVoice) { ForEach(c.voices,id:\.identifier) { Text($0.name).tag($0.identifier) } }.labelsHidden().frame(maxWidth:200)
   }
   settingRow("Hands-free","Talk without pressing a button each time.") {
    Toggle("",isOn:$c.handsFree).labelsHidden().toggleStyle(.switch).disabled(!c.voiceReady)
   }
  }
  settingRow("Her hands","Lets her scroll, click and type when you ask, only while she's on. She asks first before anything that sends or buys.") {
   Toggle("",isOn:$hands.enabled).labelsHidden().toggleStyle(.switch)
  }
 }

 // MARK: Privacy & safety

 @ViewBuilder var settingsPrivacy: some View {
  settingsHeader("Privacy & safety","What stays on this Mac, and the big off switches.")
  settingRow("Lockdown",guardWatch.locked ? "On: Friday's hands are off and risky tools are blocked. Only you can unlock." : "Off. Turn it on if anything ever feels wrong.") {
   // The look lives inside the label, so the whole orange button clicks (it was only the word before).
   Button { if guardWatch.locked { guardWatch.unlock() } else { guardWatch.lock("Matthew, from Settings") } } label: {
    Text(guardWatch.locked ? "Unlock" : "Lock down").font(.system(size:13,weight:.bold)).foregroundStyle(Color.white)
     .padding(.horizontal,14).frame(minHeight:32).background(RoundedRectangle(cornerRadius:9).fill(guardWatch.locked ? BaseUnit.pad : BaseUnit.orange))
     .contentShape(RoundedRectangle(cornerRadius:9))
   }
   .buttonStyle(.plain)
  }
  settingRow("Offline mode",guardWatch.offline ? "On: Friday only uses the brain on this Mac. Nothing goes to Google." : "Off. Turn on to keep everything on this Mac.") {
   Toggle("",isOn:Binding(get:{ guardWatch.offline },set:{ guardWatch.setOffline($0) })).labelsHidden().toggleStyle(.switch)
  }
  settingRow("Save notes about you","Only the notes you keep are saved, on this Mac. No recordings, no screenshots.") {
   Toggle("",isOn:Binding(get:{ conversation.memoryEnabled },set:{ conversation.enableMemory($0) })).labelsHidden().toggleStyle(.switch)
  }
  settingRow("Share those notes with Google","Sends your saved notes to Google when her voice starts, so she remembers you there too.") {
   Toggle("",isOn:$conversation.shareMemoryWithGoogle).labelsHidden().toggleStyle(.switch).disabled(!conversation.memoryEnabled || live.running)
  }
  settingRow("What Friday remembers","See, keep or forget any note she saved.") {
   Button("Open") { c.showPanel = false; hub.baseDeep = false; hubSelect(.memory) }.buttonStyle(.bordered)
  }
 }

 // MARK: Look

 @ViewBuilder var settingsLook: some View {
  settingsHeader("Look","How The Helm looks.")
  settingRow("Style",hub.baseUnit ? "Base unit: the dark one with pads." : "Classic: the older look with tabs at the top.",wide:true) {
   Picker("",selection:$hub.baseUnit) { Text("Base unit").tag(true); Text("Classic").tag(false) }.pickerStyle(.segmented).labelsHidden()
  }
  settingRow("Friday's corner window","When The Helm is hidden while she's on, a small Friday pops up in a corner.") {
   Toggle("",isOn:$corner.enabled).labelsHidden().toggleStyle(.switch)
  }
 }

 // MARK: Advanced

 @ViewBuilder var settingsAdvanced: some View {
  settingsHeader("Advanced","Everything else, exactly as before.")
  settingRow("All the old settings","Game window, keys, voice models, screen usage, topics and more.") {
   Button("Open") { hub.settingsTab = "old" }.buttonStyle(.bordered)
  }
  settingRow("Accounts & keys","What's connected. No passwords are ever shown.") {
   Button("Open") { c.showPanel = false; hub.baseDeep = true; hubSelect(.accounts) }.buttonStyle(.bordered)
  }
 }
}
