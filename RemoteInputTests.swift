import AppKit

#if TESTS
func runRemoteInputTests() {
    let option = remoteTriggers[0]
    func step(_ gate: inout RemoteKeyGate, _ type: CGEventType, _ code: Int64 = 61,
              _ flags: CGEventFlags = [], _ repeated: Bool = false, _ trigger: RemoteTrigger? = nil) -> Bool? {
        gate.transition(type: type, code: code, flags: flags, repeated: repeated, trigger: trigger ?? option)
    }
    var gate = RemoteKeyGate()
    featureCheck(step(&gate, .flagsChanged, 58, .maskAlternate) == nil, "Left Option is preserved")
    featureCheck(step(&gate, .flagsChanged, 61, CGEventFlags(rawValue: CGEventFlags.maskAlternate.rawValue | 0x40)) == true)
    featureCheck(step(&gate, .keyDown, 61, .maskAlternate, true) == nil && gate.held, "Repeat must not switch again")
    featureCheck(step(&gate, .flagsChanged, 61, []) == false && !gate.held)
    featureCheck(step(&gate, .flagsChanged, 61, []) == nil, "Unowned release passes through")
    featureCheck(step(&gate, .flagsChanged, 61, [.maskAlternate, .maskCommand]) == nil && !gate.held, "Other shortcuts are preserved")
    featureCheck(step(&gate, .flagsChanged, 61, .maskAlternate) == true)
    featureCheck(step(&gate, .flagsChanged, 61, .maskAlternate) == false, "Missing side flags with left modifier still held")
    for trigger in remoteTriggers {
        gate.reset()
        featureCheck(step(&gate, .keyDown, trigger.code, [], false, trigger) == true)
        featureCheck(step(&gate, .keyDown, trigger.code, [], true, trigger) == nil)
        featureCheck(step(&gate, .keyUp, trigger.code, [], false, trigger) == false)
        featureCheck(step(&gate, .keyDown, trigger.code, .maskShift, false, trigger) == nil)
    }
    for trigger in remoteTriggers.prefix(3) {
        gate.reset()
        featureCheck(step(&gate, .flagsChanged, trigger.code, CGEventFlags(rawValue: trigger.modifier.rawValue | trigger.sideMask), false, trigger) == true)
        featureCheck(step(&gate, .flagsChanged, trigger.code, [], false, trigger) == false)
    }
    let suite = "io.gksdud.remote-tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    var shortcuts: [String: Any] = [:]
    let engine = Engine(defaults: defaults, discover: { [] }, shortcutPreferences: .init(read: { shortcuts }, write: { shortcuts = $0 }, activate: {}))
    featureCheck(!engine.remoteEnabled && engine.remoteTrigger.code == 61, "Default off, right Option preselected")
    defaults.set(true, forKey: "remoteInputEnabled"); defaults.set(54, forKey: "remoteInputCode")
    featureCheck(engine.remoteEnabled && engine.remoteTrigger.code == 54)
    defaults.set(999, forKey: "remoteInputCode"); featureCheck(engine.remoteTrigger.code == 61, "Invalid preference falls back safely")
    try! engine.shortcut(target: targets[6])
    featureCheck(try! engine.reconcile() == 0, "No physical keyboard is required for the reserved shortcut")
    featureCheck(Engine.ownsShortcut(shortcuts["60"], keyCode: 80))
    engine.accessibilityTrusted = { true }
    var away = false
    engine.sessionAway = { away }
    defaults.set("30064771302", forKey: "source")
    defaults.set("F19", forKey: "target")
    defaults.set(61, forKey: "remoteInputCode")
    let owner = AppDelegate(engine: engine)
    var posted: [CGEvent] = []
    owner.postRemoteEvent = { posted.append($0) }
    func event(_ type: CGEventType, _ code: CGKeyCode = 61, _ flags: CGEventFlags = []) -> CGEvent {
        let result = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: type == .keyDown)!
        result.type = type; result.flags = flags
        result.setIntegerValueField(.eventSourceUserData, value: 0)
        return result
    }
    featureCheck(engine.defaultSources == [sources[1]] && engine.target.name == "F19", "Legacy saved keys still read")
    let down = event(.flagsChanged, 61, CGEventFlags(rawValue: CGEventFlags.maskAlternate.rawValue | 0x40))
    featureCheck(owner.handleRemoteInput(down) && owner.remoteReceived == 1 && posted.count == 1)
    featureCheck(posted[0].type == .keyDown && posted[0].getIntegerValueField(.keyboardEventKeycode) == 80)
    let shortcutFlags = nativeSwitchPulse(keyCode: 80, marker: owner.nativePulseMarker)!.0.flags
    featureCheck(shortcutFlags.contains(.maskSecondaryFn) && posted[0].flags == shortcutFlags
        && nativeSwitchPulse(from: posted[0], marker: owner.nativePulseMarker)!.0.flags == shortcutFlags,
        "The mapped F-key keeps the flags macOS's shortcut needs, without the held modifier")
    featureCheck(!owner.handleRemoteInput(posted[0]), "Own mapped F-key re-enters the native path only once")
    let native = event(.keyDown, 80); native.setIntegerValueField(.eventSourceUserData, value: owner.nativePulseMarker)
    featureCheck(!owner.handleRemoteInput(native), "Native switch pulse must not be mapped again")
    engine.paused = true
    featureCheck(!owner.handleRemoteInput(down) && posted.count == 2 && posted[1].type == .keyUp && !owner.remoteGate.held,
        "Pausing releases an owned remote key and passes new keys through")
    engine.paused = false
    featureCheck(owner.handleRemoteInput(down) && owner.remoteReceived == 2)
    away = true
    featureCheck(!owner.handleRemoteInput(down) && posted.count == 4 && posted[3].type == .keyUp && !owner.remoteGate.held,
        "Session lock releases ownership and blocks new mapping")
    away = false
    featureCheck(owner.handleRemoteInput(down))
    owner.stopKeyTap()
    featureCheck(posted.count == 6 && posted[5].type == .keyUp && owner.remoteHeldTarget == nil, "Tap teardown releases the mapped key")
    defaults.set(false, forKey: "active")
    featureCheck(!owner.handleRemoteInput(down) && !engine.active && engine.remoteEnabled && engine.remoteTrigger.code == 61,
        "Existing disabled state and remote settings are preserved")
    owner.remoteWindow = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 480, height: 390), styleMask: [], backing: .buffered, defer: false)
    owner.remoteWindow?.orderFront(nil)
    owner.remoteProbeUntil = Date().addingTimeInterval(15)
    _ = owner.handleRemoteInput(down)
    featureCheck(owner.remoteLastEvent.contains("코드 61"), "Diagnostics show key identity only")
    let last = owner.remoteLastEvent
    owner.remoteProbeUntil = .distantPast
    _ = owner.handleRemoteInput(event(.keyDown, 0))
    owner.refreshRemoteStatus()
    featureCheck(owner.remoteLastEvent == last && owner.remoteDiagnostic.stringValue.contains("확인 종료"), "Expired diagnostics stop updating")
    owner.remoteWindow?.orderOut(nil)
    print("PASS: remote modifiers and F13-F20, repeat/release ownership, no-HID mapping, marker loops, pause/lock/tap teardown, legacy preferences and transient diagnostics")
}
#endif
