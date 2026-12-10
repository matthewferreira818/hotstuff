# The Helm revamp (Signal Deck + Simple mode), branch helm-revamp

NOT on master. Goes to master only after Matthew's GO and LC-Manager's gate.

## What it is
- **Simple mode (default):** Home = orb + one Talk button + 3 cards (Needs you, Today, Your businesses). Four tabs (Home, Friday, Store, Messages), a More menu with a one-line "what this is" for every other page, a skippable first-run tour (More > Show me around), "?" help bubbles. Plain words, bigger buttons.
- **Advanced mode:** More > "Advanced mode" brings back the full Signal Deck (top tabs, green hacking area, Friday dock, Crew station, live tape). Switch back from Advanced's More menu.
- Per-chat Local Claude names in the Meeting Room (filter + "To <chat>" picker).
- Files: HubSimple.swift, HubDeck*.swift, HubCrew.swift, CrewData.swift (new); Hub.swift, HubShell.swift, HubTheme.swift, HubHome.swift, MeetingData.swift, MeetingRoom.swift, FridayOrb.swift, VentureData.swift, rebuild.sh (edited). Friday's off-limits list, Allow box, hands rules, Moomoo walls and secrets handling are untouched.

## ROLLBACK (get the old Helm back)
1. The old app is saved by every rebuild as `outputs/GameCompanion-backup.zip` next to The Helm.app (rebuild.sh makes it before installing). Unzip it over The Helm.app to restore the previous build.
2. Or rebuild from master: `git checkout master && git pull`, then run `Update Friday.command` (it only builds master).
3. Nothing in the revamp changes saved data (memory, keys, settings). The new settings keys are `hub.simple` and `hub.tourSeen`; deleting them only resets the mode/tour.
4. If merged and it must be undone: `git revert -m 1 <merge commit>` on master.

## Not tested (honest list)
- Live "talk to Friday" (mic + screen share to Google): Matthew's test, not run.
- Real VoiceOver run; High-contrast switch on the new pages; 200% text size.
- Composer "To <LC chat>" picker (compiled, not seen); the More dropdown menu itself (menus can't be screenshotted; its pages were opened directly).
- Away + alarm crew pictures were checked with a labelled test switch (`crew.testStates`) and a unit run, not with real away/failing data.
- Test builds use `-Onone` in a separate test app (own app ID); the final release build with `-O` via rebuild.sh has not been run by me.

## Friday Phase 1 pieces 2+3 (branch friday-phase1-crew)
- **Crew chat** (Messages > Crew chat; new file CrewChat.swift, last in rebuild.sh SOURCES): the room (issue 15) + Hotline (PR 35), read-only, newest at the bottom, one switch "Show technical lines". A failed read shows an empty list and "Couldn't load the room (as of <time>)".
- **Honest numbers** on Simple Home: "as of <time>, from <source>" under every number; failed read = "unknown (couldn't reach <source>)", never the last good value. Orders come only from Stripe's read-only key; without it: "Orders: not tracked yet".
- **ROLLBACK:** same as above (old build zip, or rebuild master). These pieces add no saved data. To drop just this work: `git revert` the merge, or rebuild from `friday-phase1`/master without CrewChat.swift (remove it from SOURCES and the `meeting.tab == 6` lines in MeetingRoom.swift).
- **Test-only switches** (never set in the real app): `test.failChat`, `test.failStore`, `hub.testStart`, `hub.testHour`.
- **Not tested:** noise-switch behaviour on every message shape (only a sample of real lines); Stripe orders path with a real key (no key on this Mac, so "not tracked yet" is what shows); long-run refresh over hours; VoiceOver on the new views; real app (-O build).

## Phase 1 polish round
- Messages (Simple mode) opens on the crew chat only: header "Your crew's messages.", ONE Filter button (everyone / one chat / other views), Refresh, the chat, the "Show technical lines" switch. Friday's Switchboard lines show only when the switch is ON.
- Crew strip: CrewSignals.token is set from the Helm's saved GitHub access (MeetingHub.refresh); no new key, no new Keychain entry. Keyless it stays at one read per 6 min.
- Plain words: "Meeting Room" and "snapshots" wording removed from Home.
- ROLLBACK: same as above; or revert the polish commit(s) on friday-phase1-crew.
- Not tested: the Filter menu items (menus can't be screenshotted), the token path with a real saved key on the crew strip (this Mac's test copy read the room without error but the strip's 3-min cadence was not timed), -O release build.

## Phase 1 polish round 2
- Friday page (Simple mode): orb, then the chat box, then ONE Voice button; voice/hands/clip controls and the Google Live pill appear only when Voice is opened or voice is on. Advanced mode keeps the old layout (deckFridayFull).
- Store tab: orders journey line on top ("Orders: not tracked yet · Goal: first sale", same source as Home), plain visitor wording (Visitors today / This week / This month), "as of <time>, from GoatCounter".
- ROLLBACK: revert the polish-2 commit on friday-phase1-crew. Not tested: Voice controls with a live session on, Store with a real Stripe key, Sources/Catalog/Sales sub-tabs wording, -O build.

## Rate-limit fix (GitHub free limit)
- GitHubRead.swift: every GitHub read goes key -> Matthew's gh login -> keyless. A used-up free limit (403/429, remaining 0) shows "GitHub's free limit is used up. Trying again at <time>." on Messages, Home and the crew strip, and the Meeting Room retries right after the reset. Offline check: checks/githubread_check.swift (run checks/run.sh). Test hook: test.forceLimit.
- ROLLBACK: revert this commit; the app then reads keyless/with the saved key as before.
- Not tested: gh not logged in / missing on a real install (falls back to keyless), the auto-retry firing at the reset time, -O build.

## Base unit (branch friday/helm-base-unit, 2026-12-08)
- **What:** a new default look, chosen by Matthew from three directions ("3rd seems interesting", "dark mode on all the time"). The Helm is one dark piece of gear: a big screen shows the room you're in, 6 pads along the bottom pick the room (home, friday, core, crew, memory, biz; ⌘1-⌘6), Friday sits on the right with the one orange Talk button and an "ask anything" line. A taped "reserved" pad and a "+" pad leave room to grow. Rooms with more than one page get small tabs on the screen (core: Command Core's 6 tabs; crew: jobs, messages; biz: East Coast Social, store, stock bot). Pages without a pad (Launchpad, Game, Accounts, Stream, Helper, Council) are still one ⌘K away.
- **Files:** HubBaseUnit.swift (new, in rebuild.sh SOURCES); Hub.swift (hub.baseUnit, addPadOpen), HubShell.swift (hubShell picks the look), HubDeck.swift + HubSimple.swift (a "Base unit" line in each More menu). Every page inside the screen is the same real page as before: nothing new reads, sends, posts, spends or trades. Friday's locks, Allow box and secrets handling are untouched.
- **ROLLBACK:** "Classic" in the base unit's top bar brings back Simple/Advanced at once (saved as `hub.baseUnit` = false). Or revert the merge, or restore outputs/GameCompanion-backup.zip as above. No saved data changes.
- **Tested:** -Onone compile of all 98 sources (exit 0); a test copy (own app ID local.mattyb.helmbase, launched in the background) showed home, core and biz with real data, pads and sub-tabs switching.
- **Not tested:** Talk button in a live session (not pressed: it shares mic and screen with Google), ⌘1-⌘6 keys, the "+" popover, narrow window (compact: 4 pads a row), Classic ↔ Base unit switch round trip, VoiceOver, High contrast, -O release build.
- **Update note:** the base unit becomes the default for everyone on update (`hub.baseUnit` starts true), so the old Simple default is skipped until "Classic" is pressed. Matthew chose this look.
- **Review fixes (New beginning, 12-08):** the Friday column steps aside on the friday and home pads (they already show her orb and Talk), and a narrow window gets a slim Talk + ask bar above the pads.
- **Next:** "needs you" lamps on pads (only from real data), knobs once Matthew picks which real settings they turn.

## Calmer rooms (branch helm/calm-rooms, 2026-12-08)

Matthew: "inside the tabs are crowded ... make me the most effective, ready to use, user friendly tabs."
- **What:** every pad opens on a calm front page that answers one question (today "What needs me?", money "Are we making money?",
  crew "Who's doing what?", mac "Is everything safe?", friday = chat + Talk, memory = search/Keep/Forget). Same shape everywhere:
  a "brief ▸" line from a fixed template on real data, at most three things, one orange button (in the brief line), at most
  three "more:" links. Every full page is still one tap away under "more:" or ⌘K; inside one, a "‹ room" chip goes back.
- **Pads (fixed order):** ⌘1 today · ⌘2 friday · ⌘3 money · ⌘4 crew · ⌘5 mac · ⌘6 memory · reserved · +.
- **Data:** needs-you = the same CONFIRM:/URGENT: list as before (one source); real money = Stripe only, with "as of"; practice
  robots sit apart under money's "more:"; the funnel (emailed → replied → said yes → paying) is read at run time from the send and
  reply logs in Helm-Private on this Mac, so no prospect numbers or names live in this public repo. Paying shows "?" until it has
  a real record. Crew shows only the Crew of 5, faded when its last post is over a day old.
- **Files:** HubRooms.swift (new), HubBaseUnit.swift (pads, front switch, back chip), Hub.swift (baseDeep, baseMore), rebuild.sh.
- **Tested:** compiled clean; test copy local.mattyb.helmrooms opened in the background, all six pads clicked, real numbers shown.
- **Not tested:** the real app (not touched), the narrow-window layout, "Run a check now" end to end.
- **Rollback:** revert this branch's commit; "Classic" in the top bar still switches to the old look.
- **Locked pad (same branch):** the taped pad becomes a locked pad when ~/Claude/friday-private/helm-pad.json exists (private,
  on his Mac only; it holds the pad's label and which private folder it watches, so this public code never names the project).
  Opens only after Touch ID or the Mac password (macOS asks), locks again when he leaves the room. Read-only inside: newest
  checkpoint, newest log's progress line and last sample. No file = the old taped "reserved" pad. HubPrivatePad.swift.

## Red front (branch helm/red-front, 2026-12-08)
- **What:** Matthew's own black-and-red design, mixed from his picks: Friday's orb in the middle (slow breathing, soft ripples, toned-down glow), frosted tiles on both sides: status (Mac checks, daily jobs, what needs you), the Crew of 5 (dots from their newest posts), the practice stock robots vs just holding SPY (crypto and benchmark-less robots left out and said so; oldest reading shown), and "while you were away" (needs-you first, then the crew's newest posts). Top tabs: Home, Friday, Money, Robots, Team, Mac, Memory, key (⌘ numbers match the base unit's pads; Robots ⌘8). Tiles fade in; the red tab pill slides. Grows with the window (side tiles ~a quarter of the width each; the crew list shows what each one is doing when wide).
- **Files:** HubRedFront.swift (new, in rebuild.sh SOURCES); Hub.swift (hub.redFront, default true), HubShell.swift (hubShell picks it), HubBaseUnit.swift ("Red look" button), CompanionInterface.swift (observes FridayDM/FridayMeModel for the box; tab namespace).
- **Sends nothing new:** the box sends a PRIVATE message (same inbox as the friday room); Talk is the same button; "Tune with Friday" only types a draft. Other tabs show the same real room pages.
- **ROLLBACK:** "Base unit" (top bar) brings back the pads look (`hub.redFront` = false). Or revert the branch / restore the backup zip.
- **Tested:** -Onone compile of all sources; test copy (app ID local.mattyb.helmred, background) at 900x640 with real data. An independent review found 7 bugs (double send, Bitcoin mixed into the SPY total, green "nothing needs you" before loading, unknown Mac checks shown as safe, stale robot time, Robots tab highlight, ⌘ numbers); all fixed.
- **Not tested:** full screen by me (Matthew looked: "looking good"), Talk in a live session, Reduce Motion, VoiceOver, -O release build, the other tabs' pages in the red frame.
- **Every room in red (same day, Matthew: "I meant the others too"):** BaseUnit's colours and HubTheme's surfaces read `hub.redFront`, so the room fronts (Friday, Money, Team, Mac, Memory, key) and the full pages (stock robots, etc.) turn black-and-red at once; Friday's chat bubbles and Send are red. The base unit and High contrast are unchanged. Checked in the test copy: Friday, Money, Robots, Team, Mac, Memory, and Home in full screen.
- **Powerhouse 1-3 (same day, Matthew picked "1, 2 and 3"):** (1) each failing daily job on Home shows why (the failing step, read from GitHub) with Ask Friday / Open, and Re-run (`gh run rerun --failed`, his own gh login) ONLY for jobs that don't post: GitHub re-runs a whole job, so a posting job could post twice (review catch); posting jobs get Ask Friday, who checks what went out first. Re-run states are honest (busy while running, "re-ran and failed again" only after GitHub showed it running). (2) quick-job chips under Friday's box, built from real state; they add to the draft, never send, never wipe what he typed. (3) the read-only Mac check runs once by itself when Home opens. Not tested: pressing Re-run on a real non-posting job (none failing today), Ask Friday end to end.
- **Waiting on you (same day, Matthew: "this is supposed to be my main hub and access point"):** top of Home's right column. One box for everything waiting on him: the crew's CONFIRM:/URGENT: asks (3 days) and prospects whose newest reply-log line (Helm-Private ecs/replies-log.csv, read on this Mac only) is YES or QUESTION (7 days). Urgent first, then prospect replies, then asks; only the cards that fit show, the rest are "+ N more". Yes (room asks only) shows the exact words, then "Post yes" posts "Yes, go ahead (re: ...)" in the room as him, to whoever asked (an LC chat keeps its name); no posting key opens the reply box instead. An ask counts as answered once his yes is in the thread (any Mac). Prospect replies never get a Yes: Ask Friday drafts, he sends (rule 3). Not now hides until 6 AM tomorrow (saved). Status lost its "needs you" line (the box replaces it). Reviewed (6 fixes: double-yes, composer target, column overflow, LC tag, reply-log tie, redraw cost). Tested: the box, Yes → confirm → Cancel in the test copy. Not tested: actually posting a yes.
- **Morning brief card (same day):** sits in Friday's spot on Home when her last reply is more than 6 hours old (a fresh reply takes the spot back). Four plain lines: Crew (posts since 6 PM yesterday, newest two), Jobs (how many ran, which are failing), Emails (today's batch by "Send date:" + "Status: SEND" entries, last send from ecs/send-log.csv, replies this week) and You (the Waiting on you count). "Plan my day" now hands Friday those four lines. Read-only; unknown stays "unknown". Tested in the test copy; not tested: a day that has a batch.

## Group chat tab (branch friday/helm-group-chat, 2026-12-10)
- **What:** Matthew: "a new chat tab in the helm for the 4 of us". A "Group" top tab (⌘7) in the red look, a "Group" segment in the Meeting Room, and "Group chat" in the Simple-mode filter menu all open GroupChatPage: one private timeline with name tags, a box and Send.
- **Private by construction:** messages live only in ~/Claude/friday-private/helm-group-chat/chat.jsonl on his Mac (folder 700). Members come from members.txt there, so this public code names nobody. Claude chats post with that folder's say.sh and watch the file. Nothing reads or writes GitHub, the room or the network.
- **Files:** GroupChat.swift (new, in rebuild.sh SOURCES); MeetingRoom.swift (tag 7), HubRedFront.swift (Group tab + highlight), HubSimple.swift (menu item).
- **Tested:** -Onone compile of all sources (exit 0); a test copy (app ID local.mattyb.helmgroup) launched in the background. say.sh wrote a line to chat.jsonl.
- **Tested on screen (4:06 AM):** the Group tab in the test copy showed all four names and the messages from Friday, ClickTerm and Clickterm help. Not tested: typing in the box and pressing Send.
- **Rollback:** revert this branch's commit; the chat file stays on his Mac and nothing else reads it.
- **One look only (same day, Matthew: "we dont need the other versions"):** the Red look always opens (hub.baseUnit / hub.redFront start true and ignore what was saved); the red bar's "Base unit" button is gone. The code for the other looks is still there.
- **Polish (same day: "some button hitboxes are too small"):** a hubHitArea helper (Hub.swift) grows small links' click area without moving anything; contentShape on pills, chips, rows and icon buttons so their gaps click too; the Settings "Lock down" button clicked only on its word (fixed). Compiled clean; on screen only the Home and Group pages were looked at.
