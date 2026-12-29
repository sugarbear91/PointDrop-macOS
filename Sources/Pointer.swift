import AppKit

// No event taps, screen capture, synthetic input, persistent system changes or private APIs.
final class Pointer: ObservableObject {
    @Published var active = false
    private var timer: Timer?
    private var panel: NSPanel?
    private let view = NSImageView()
    private var role = "Normal"
    private var lastProbe = 0.0
    private var pressedAt: Double?
    private let known: [(String,NSCursor)] = [
        ("Normal",.arrow),("Text",.iBeam),("Link",.pointingHand),("Grab",.openHand),
        ("Grabbing",.closedHand),("Precision",.crosshair),("Unavailable",.operationNotAllowed),
        ("Copy",.dragCopy),("Horizontal resize",.resizeLeftRight),("Vertical resize",.resizeUpDown)
    ]
    private var hiddenByUs = false
    private var observers = [NSObjectProtocol]()
    func restoreSystemPointer() {
        if hiddenByUs {
            hiddenByUs = false
            NSCursor.unhide()
        }
    }
    private func protectPointer() {
        for event in [NSApplication.willResignActiveNotification, NSApplication.willTerminateNotification, NSApplication.willHideNotification, NSWindow.willCloseNotification] {
            observers.append(NotificationCenter.default.addObserver(forName:event,object:nil,queue:.main) { [weak self] _ in
                self?.restoreSystemPointer()
            })
        }
    }
    func stop() {
        restoreSystemPointer()
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers.removeAll()
        timer?.invalidate(); timer = nil
        panel?.orderOut(nil); panel = nil; pressedAt = nil; active = false
    }
    func start(_ library: Library, reactive: Bool) throws {
        stop()
        var lookup = [String:(NSImage,NSPoint)](), sequence = [(NSImage,Double)]()
        func render(_ item: Item) throws -> (NSImage,NSPoint) {
            let im = try decodeImage(item.image,bound:256,package:true)
            guard item.meta.valid(im) else { throw Problem() }
            return (im.ns,NSPoint(x:item.meta.hotspot[0],y:item.meta.hotspot[1]))
        }
        for (r,id) in library.assignments {
            if let item = library.item(id) { lookup[r] = try render(item) }
        }
        var duration = 0.0
        if reactive {
            let c = try library.validateAnimation()
            let idle = try render(c)
            for key in library.selected { lookup[key] = idle }
            for frame in library.frames {
                duration += Double(frame.meta.delay) / (10 * Double(library.speed))
                let im = try decodeImage(frame.image,bound:96,package:true)
                sequence.append((im.square(Int(idle.0.size.width)).ns,duration))
            }
        }
        guard !lookup.isEmpty else { throw Problem("Assign a cursor first.") }
        let window = NSPanel(contentRect:.zero,styleMask:[.borderless,.nonactivatingPanel],backing:.buffered,defer:false)
        window.level = .floating; window.isOpaque = false; window.backgroundColor = .clear
        window.ignoresMouseEvents = true; window.hasShadow = false; window.hidesOnDeactivate = false
        window.collectionBehavior = [.canJoinAllSpaces,.fullScreenAuxiliary,.ignoresCycle]
        window.contentView = view; panel = window
        let tick = Timer(timeInterval:1.0/60,repeats:true) { [weak self] _ in
            guard let self, let panel = self.panel else { return }
            let now = ProcessInfo.processInfo.systemUptime
            if now-self.lastProbe > 0.1 {
                self.lastProbe = now
                let current: NSCursor? = NSCursor.currentSystem
                let rep = current?.image.tiffRepresentation
                self.role = self.known.first { pair in
                    pair.1 === current || (rep != nil && pair.1.image.tiffRepresentation == rep)
                }?.0 ?? "Normal"
            }
            guard let (idle,hot) = lookup[self.role] ?? lookup["Normal"] else {
                self.restoreSystemPointer(); panel.orderOut(nil); self.pressedAt = nil; return
            }
            var image = idle
            if reactive && library.selected.contains(self.role) && NSEvent.pressedMouseButtons & 1 != 0 {
                if self.pressedAt == nil { self.pressedAt = now }
                let t = (now - (self.pressedAt ?? now)).truncatingRemainder(dividingBy:duration)
                image = sequence.first { t < $0.1 }?.0 ?? idle
            } else { self.pressedAt = nil }
            let p = NSEvent.mouseLocation
            self.view.image = image
            panel.setFrame(NSRect(x:p.x-hot.x,y:p.y+hot.y-image.size.height,width:image.size.width,height:image.size.height),display:true)
            if !panel.isVisible { panel.orderFrontRegardless() }
            // Balance each hide with exactly one unhide. Never hide over another app.
            let top = NSApp.isActive ? NSWindow.windowNumber(at:p,belowWindowWithWindowNumber:0) : -1
            let target = top == panel.windowNumber ? NSWindow.windowNumber(at:p,belowWindowWithWindowNumber:top) : top
            if NSApp.isActive, let editor = NSApp.mainWindow, editor.isVisible,
               !editor.isMiniaturized, editor.contentLayoutRect.contains(editor.convertPoint(fromScreen:p)),
               target == editor.windowNumber,
               panel.isVisible, !NSApp.isHidden {
                if !self.hiddenByUs { NSCursor.hide(); self.hiddenByUs = true }
            } else { self.restoreSystemPointer() }
        }
        protectPointer()
        timer = tick; RunLoop.main.add(tick,forMode:.common); active = true
    }
}
