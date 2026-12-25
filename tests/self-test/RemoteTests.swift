import AppKit
import Carbon
import UniformTypeIdentifiers

#if TESTS
func runRemoteTests() {
    let command: CGEventFlags = .maskCommand, none: CGEventFlags = []
    var gate = LoneCommandGate()
    precondition(gate.flagsChanged(command, remote: true, now: 1) == nil && gate.flagsChanged(none, remote: true, now: 1.1) == 1, "Command alone switches on release")
    precondition(gate.flagsChanged(command, remote: true, now: 2) == nil && gate.flagsChanged(none, remote: true, now: 2.6) == nil, "Held, it is not a switch")
    _ = gate.flagsChanged(command, remote: true, now: 3); gate.interrupt()
    precondition(gate.flagsChanged(none, remote: true, now: 3.1) == nil, "A key or click in between makes it a shortcut")
    _ = gate.flagsChanged(command, remote: true, now: 4)
    precondition(gate.flagsChanged([.maskCommand, .maskShift], remote: true, now: 4.05) == nil && gate.flagsChanged(command, remote: true, now: 4.1) == nil
        && gate.flagsChanged(none, remote: true, now: 4.15) == nil, "Another modifier during the press")
    _ = gate.flagsChanged(.maskShift, remote: true, now: 5)
    precondition(gate.flagsChanged([.maskCommand, .maskShift], remote: true, now: 5.05) == nil && gate.flagsChanged(command, remote: true, now: 5.1) == nil
        && gate.flagsChanged(none, remote: true, now: 5.15) == nil, "Command pressed under another modifier")
    precondition(gate.flagsChanged(command, remote: false, now: 6) == nil && gate.flagsChanged(none, remote: false, now: 6.1) == nil, "This Mac's own Command is left alone")
    precondition(gate.flagsChanged(command, remote: true, now: 7) == nil && gate.flagsChanged(none, remote: false, now: 7.1) == nil, "Released by another keyboard")
    precondition(gate.flagsChanged([.maskCommand, .maskAlphaShift], remote: true, now: 8) == nil
        && gate.flagsChanged(.maskAlphaShift, remote: true, now: 8.1) == 8, "Caps Lock on does not count as a modifier")
    precondition(gate.flagsChanged(.maskAlternate, remote: true, now: 9) == nil && gate.flagsChanged(none, remote: true, now: 9.1) == nil, "Only Command")

    var looked = 0
    var senders = RemoteSenders(path: { pid in
        looked += 1
        return [7: "/Applications/Parsec.app/Contents/MacOS/parsecd", 8: "/Applications/Hammerspoon.app/Contents/MacOS/Hammerspoon",
                10: "/System/Library/PrivateFrameworks/CoreParsec.framework/parsecd"][pid]
    })
    precondition(senders.contains(7) && senders.contains(7) && !senders.contains(8) && !senders.contains(9) && !senders.contains(10) && looked == 4,
                 "Each process is looked up once, and macOS's own parsecd is not Parsec's")

    let name = "io.gksdud.remote-tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: name)!
    defer { defaults.removePersistentDomain(forName: name) }
    let engine = Engine(defaults: defaults, discover: { [] })
    engine.accessibilityTrusted = { true }; engine.sessionAway = { false }
    let delegate = AppDelegate(engine: engine)
    precondition(!delegate.watchesRemoteInput && !engine.remoteCommand && engine.syncMode == .off, "Off until chosen")
    defaults.set(true, forKey: "remoteCommand"); precondition(delegate.watchesRemoteInput)
    defaults.set(false, forKey: "remoteCommand"); defaults.set("always", forKey: "sync"); precondition(delegate.watchesRemoteInput && engine.syncMode == .always)
    defaults.set("nonsense", forKey: "sync"); precondition(engine.syncMode == .off)
    // Input the HID system reports as its own, from a service the kernel has, is this Mac's keyboard.
    delegate.remoteSenders = RemoteSenders(path: { $0 == 7 ? "/Applications/Parsec.app/Contents/MacOS/parsecd" : nil })
    delegate.remoteKeyboards.inKernel = { _ in true }
    func key(pid: Int64) -> CGEvent {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: true)!
        event.setIntegerValueField(.eventSourceUnixProcessID, value: pid); return event
    }
    delegate.noteRemoteInput(key(pid: 7), type: .keyDown); precondition(delegate.remoteControlled, "Keys parsecd posts are another machine's")
    delegate.noteRemoteInput(key(pid: 8), type: .keyDown); precondition(delegate.remoteControlled, "Another app's posted key says nothing of who is typing")
    delegate.noteRemoteInput(key(pid: 0), type: .flagsChanged); precondition(delegate.remoteControlled, "A lock set by software changes the modifiers too")
    delegate.noteRemoteInput(key(pid: 0), type: .keyDown); precondition(!delegate.remoteControlled, "This Mac's keyboard ends it")

    // NoMachine posts either side of a modifier with the left one's key code; the flags tell the side.
    let node = "/Applications/NoMachine.app/Contents/Frameworks/bin/nxnode.bin"
    delegate.noMachineSenders = RemoteSenders(RemoteSenders.noMachine, path: { [7: "/Applications/Parsec.app/Contents/MacOS/parsecd", 9: node][$0] })
    let right = CGEventFlags(rawValue: 0x80060), left = CGEventFlags(rawValue: 0x80020), f19 = Int64(engine.target.keyCode)
    func posted(_ code: Int, down: Bool = true, _ flags: CGEventFlags = [], pid: Int64 = 9) -> CGEvent {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: CGKeyCode(code), keyDown: down)!
        event.flags = flags; event.setIntegerValueField(.eventSourceUnixProcessID, value: pid)
        delegate.mapNoMachineKey(event); return event
    }
    func code(_ event: CGEvent) -> Int64 { event.getIntegerValueField(.keyboardEventKeycode) }
    engine.defaultSources = [sources[1]]
    precondition(!engine.noMachineCompat && posted(kVK_Option, right).type == .flagsChanged, "Off until chosen")
    defaults.set(true, forKey: "noMachineCompat")
    precondition(!delegate.watchesRemoteInput, "It has no part in syncing")
    var event = posted(kVK_Option, right)
    precondition(event.type == .keyDown && code(event) == f19 && event.flags == .maskSecondaryFn, "The right Option is the mapped F-key")
    precondition(nativeSwitchPulse(from: event, marker: 1)?.0.flags == .maskSecondaryFn, "It switches as a mapped key does")
    // A switch made while NoMachine's keys come in has their source, or NoMachine drops the ones after it.
    let pulse = nativeSwitchPulse(keyCode: engine.target.keyCode, marker: 1)!.0, own = pulse.getIntegerValueField(.eventSourceStateID)
    delegate.noMachineSource = 77; delegate.adoptNoMachineSource(pulse)
    precondition(pulse.getIntegerValueField(.eventSourceStateID) == 77 && own != 77)
    _ = posted(kVK_ANSI_A, pid: 9); precondition(delegate.noMachineSource != nil)
    for pid in [Int64(0), 7] { _ = posted(kVK_ANSI_A, pid: 9); _ = posted(kVK_ANSI_A, pid: pid); precondition(delegate.noMachineSource == nil, "Other input takes it back") }
    event = posted(kVK_Option, right); precondition(event.type == .flagsChanged && event.flags.isEmpty, "A repeat is no press")
    event = posted(kVK_ANSI_A, right); precondition(event.type == .keyDown && event.flags.isEmpty, "A key typed before the release is typed plain")
    event = posted(kVK_ANSI_A, right, pid: 7); precondition(event.flags == right, "Another sender's keys keep theirs")
    defaults.set(false, forKey: "noMachineCompat")
    event = posted(kVK_Option, down: false); precondition(event.type == .keyUp && code(event) == f19, "The release follows its press")
    precondition(posted(kVK_Option, down: false).type == .flagsChanged && delegate.rightModifiers.held.isEmpty)
    defaults.set(true, forKey: "noMachineCompat")
    precondition(posted(kVK_Option, right).type == .keyDown && posted(kVK_Option, down: false, CGEventFlags(rawValue: 0x40)).type == .keyUp
        && posted(kVK_Option, right).type == .keyDown && posted(kVK_Option, down: false).type == .keyUp, "A side left behind does not hold the key down")
    precondition(posted(kVK_Option, left).type == .flagsChanged && posted(kVK_Option, right, pid: 7).type == .flagsChanged
        && posted(kVK_Option, right, pid: 0).type == .flagsChanged, "The left Option, Parsec's and this Mac's own stay modifiers")
    precondition(posted(kVK_Command, CGEventFlags(rawValue: 0x100010)).type == .flagsChanged && posted(kVK_ANSI_A, right).flags == right, "So does one that is no Korean/English key")
    engine.defaultSources = [sources[0], sources[3]]
    for (key, flags) in [(kVK_Command, UInt64(0x100010)), (kVK_Control, 0x42000)] {
        precondition(posted(key, CGEventFlags(rawValue: flags)).type == .keyDown && code(posted(key, down: false)) == f19, "The other right modifiers")
    }
    engine.sessionAway = { true }
    precondition(posted(kVK_Command, CGEventFlags(rawValue: 0x100010)).type == .flagsChanged, "On the lock screen no key switches")
    engine.sessionAway = { false }
    // A source's own key goes to that source's F-key.
    defaults.set(true, forKey: "addedSources"); engine.sourceKeys = ["com.example.source": sources[1]]
    event = posted(kVK_Option, right)
    precondition(event.type == .keyDown && code(event) == engine.sourceKeyTargets[sources[1]].map { Int64($0.keyCode) } && code(event) != f19)
    _ = posted(kVK_Option, down: false)
    defaults.set(false, forKey: "addedSources"); defaults.set(false, forKey: "noMachineCompat")

    // The apps this Mac types on another machine with.
    let apps = delegate.remoteApps, parsec = RemoteApps.initial[0]
    var front: String? = parsec.bundleID
    delegate.frontBundleID = { front }
    precondition(apps.list == [parsec] && delegate.remoteControlling, "Parsec is listed until the list is changed")
    front = universalControlID; precondition(delegate.remoteControlling, "Universal Control needs no listing")
    front = "com.example.Remote"; precondition(!delegate.remoteControlling)
    front = nil; precondition(!delegate.remoteControlling)
    let other = RemoteApp(bundleID: "com.example.Remote", name: "Another")
    apps.add(other); apps.add(other)
    front = other.bundleID
    precondition(apps.list == [other, parsec] && delegate.remoteControlling, "Sorted by name, each app once")
    precondition(RemoteApps(defaults: UserDefaults(suiteName: name)!).list == [other, parsec], "The list survives restart")
    apps.remove(parsec.bundleID); front = parsec.bundleID
    precondition(apps.list == [other] && !delegate.remoteControlling, "An app taken off the list is an app like any other")
    apps.remove(other.bundleID); front = universalControlID
    precondition(apps.list.isEmpty && delegate.remoteControlling, "An emptied list stays empty")
    defaults.set(Data("bad-data".utf8), forKey: "sync.apps"); precondition(apps.list == [parsec])
    print("PASS: lone Command press, hold, interruption and other modifiers, remote senders looked up once, remote input noticed and ended, NoMachine's right modifiers mapped, remote apps listed")
}
#endif
