import Cocoa
import IOKit.hid
import UniformTypeIdentifiers

// ---------- Dil ----------
// Sistem dili Türkçe ise Türkçe, diğer tüm dillerde İngilizce
let isTR = Locale.preferredLanguages.first?.lowercased().hasPrefix("tr") ?? false
func L(_ tr: String, _ en: String) -> String { isTR ? tr : en }

// ---------- Veri ----------
struct Mapping: Codable { var device: String; var page: Int; var usage: Int; var k1: Int; var k2: Int?; var mouse: String?; var app: String?; var layer: Int?; var gesture: [[Double]]?; var k3: Int? }

enum Layout {
    static let w: CGFloat = 320          // pencere 350 px, kenarlarda 15 px boşluk

    static func text(_ s: String, size: CGFloat = 11, color: NSColor = .secondaryLabelColor) -> NSTextField {
        let t = NSTextField(wrappingLabelWithString: s)
        t.font = .systemFont(ofSize: size); t.textColor = color
        t.widthAnchor.constraint(equalToConstant: w).isActive = true
        return t
    }
    static func row(_ v: [NSView], spacing: CGFloat = 8) -> NSStackView {
        let s = NSStackView(views: v); s.spacing = spacing; s.distribution = .fill
        s.widthAnchor.constraint(equalToConstant: w).isActive = true
        return s
    }
}

final class FlippedView: NSView { override var isFlipped: Bool { true } }

let modFlag: [Int: CGEventFlags] = [
    54: .maskCommand, 55: .maskCommand, 56: .maskShift, 60: .maskShift,
    58: .maskAlternate, 61: .maskAlternate, 59: .maskControl, 62: .maskControl, 63: .maskSecondaryFn]
let modNSFlag: [Int: NSEvent.ModifierFlags] = [
    54: .command, 55: .command, 56: .shift, 60: .shift,
    58: .option, 61: .option, 59: .control, 62: .control, 63: .function]

let rt = L("sağ", "right")
let names: [Int: String] = [
    0:"A",11:"B",8:"C",2:"D",14:"E",3:"F",5:"G",4:"H",34:"I",38:"J",40:"K",37:"L",46:"M",
    45:"N",31:"O",35:"P",12:"Q",15:"R",1:"S",17:"T",32:"U",9:"V",13:"W",7:"X",16:"Y",6:"Z",
    18:"1",19:"2",20:"3",21:"4",23:"5",22:"6",26:"7",28:"8",25:"9",29:"0",
    36:"Return",76:"Enter",53:"Esc",49:L("Boşluk","Space"),48:"Tab",51:"Delete",117:L("Sil (ileri)","Fwd Delete"),
    123:"←",124:"→",125:"↓",126:"↑",115:"Home",119:"End",116:"PageUp",121:"PageDown",
    122:"F1",120:"F2",99:"F3",118:"F4",96:"F5",97:"F6",98:"F7",100:"F8",101:"F9",109:"F10",103:"F11",111:"F12",
    55:"⌘ Command",54:"⌘ Command (\(rt))",56:"⇧ Shift",60:"⇧ Shift (\(rt))",
    58:"⌥ Option",61:"⌥ Option (\(rt))",59:"⌃ Control",62:"⌃ Control (\(rt))",63:"fn",
    43:",",47:".",44:"/",41:";",39:"'",33:"[",30:"]",42:"\\",27:"-",24:"=",50:"`"
]
// Medya/sistem tuşları (ses, parlaklık…): kod = 1000 + NX tuş numarası
let mediaNames: [Int: String] = [
    0:L("🔊 Ses +","🔊 Vol +"), 1:L("🔉 Ses −","🔉 Vol −"), 7:L("🔇 Sessiz","🔇 Mute"),
    2:L("☀︎ Parlaklık +","☀︎ Bright +"), 3:L("☀︎ Parlaklık −","☀︎ Bright −"),
    16:L("⏯ Oynat/Duraklat","⏯ Play/Pause"), 17:L("⏭ Sonraki","⏭ Next"), 18:L("⏮ Önceki","⏮ Previous"),
    21:L("⌨︎ Klavye ışığı +","⌨︎ Kbd light +"), 22:L("⌨︎ Klavye ışığı −","⌨︎ Kbd light −"), 23:L("⌨︎ Klavye ışığı aç/kapa","⌨︎ Kbd light toggle"),
    14:L("⏏ Çıkar","⏏ Eject")
]
// Bazı klavyelerde ses/parlaklık normal tuş kodu olarak gelir → medya koduna çevrilir
let keyToMedia: [Int: Int] = [72: 1000, 73: 1001, 74: 1007, 144: 1002, 145: 1003]
func keyName(_ c: Int) -> String {
    if c >= 1000 { return mediaNames[c - 1000] ?? L("Medya#", "Media#") + "\(c - 1000)" }
    return names[c] ?? L("Tuş#", "Key#") + "\(c)"
}

// Tuş kutusunda az yer kaplaması için kısa gösterim (değiştirici tuşlar yalnızca simge)
func keyShort(_ c: Int) -> String {
    let n = keyName(c)
    guard modFlag[c] != nil else { return n }
    let sym = String(n.prefix(while: { $0 != " " }))
    return [54, 60, 61, 62].contains(c) ? sym + "ᴿ" : sym
}

let consumerNames: [Int: String] = [
    0x40:L("Menü","Menu"), 0x41:L("Tamam (OK)","OK"), 0x42:L("Yukarı","Up"), 0x43:L("Aşağı","Down"), 0x44:L("Sol","Left"), 0x45:L("Sağ","Right"), 0x46:L("Menü Çıkış","Menu Exit"),
    0x223:"Home", 0x224:L("Geri","Back"), 0x30:L("Güç","Power"), 0xE9:L("Ses +","Vol +"), 0xEA:L("Ses −","Vol −"), 0xE2:L("Sessiz","Mute"),
    0xCD:L("Oynat/Duraklat","Play/Pause"), 0xB5:L("Sonraki","Next"), 0xB6:L("Önceki","Previous")
]
let padSynthNames: [Int: String] = [
    0x100:L("D-pad Yukarı","D-pad Up"), 0x101:L("D-pad Sağ","D-pad Right"), 0x102:L("D-pad Aşağı","D-pad Down"), 0x103:L("D-pad Sol","D-pad Left"),
    0x110:L("Sol çubuk Sol","Left stick Left"), 0x111:L("Sol çubuk Sağ","Left stick Right"),
    0x112:L("Sol çubuk Yukarı","Left stick Up"), 0x113:L("Sol çubuk Aşağı","Left stick Down"),
    0x114:L("Eksen Z −","Axis Z −"), 0x115:L("Eksen Z +","Axis Z +"),
    0x116:L("Sağ çubuk Sol","Right stick Left"), 0x117:L("Sağ çubuk Sağ","Right stick Right"),
    0x118:L("Sağ çubuk Yukarı","Right stick Up"), 0x119:L("Sağ çubuk Aşağı","Right stick Down"),
    0x11A:L("Eksen Rz −","Axis Rz −"), 0x11B:L("Eksen Rz +","Axis Rz +"),
    0x120:L("Tetik (gaz)","Trigger (accel)"), 0x121:L("Tetik (fren)","Trigger (brake)")
]
func sourceName(_ page: Int, _ usage: Int) -> String {
    if page == 0x09 { return L("Oyun kolu düğmesi ", "Gamepad button ") + "\(usage)" }
    if page == 0x01, let n = padSynthNames[usage] { return n }
    if page == 0x0C, let n = consumerNames[usage] { return "\(n) (0x\(String(usage, radix: 16)))" }
    return L("Tuş", "Key") + " (" + codeLabel(page, usage) + ")"
}
// Satırda yalnızca kod görünür: sayfa:kullanım (hex)
func codeLabel(_ page: Int, _ usage: Int) -> String { String(format: "%02X:%X", page, usage) }

// ---------- Ayarlar (çubuk + sayı kutusu) ----------
final class Setting: NSObject {
    let key: String, title: String, lo: Double, hi: Double
    private(set) var value: Double

    init(_ key: String, _ title: String, _ lo: Double, _ hi: Double, _ def: Double) {
        self.key = key; self.title = title; self.lo = lo; self.hi = hi
        let v = UserDefaults.standard.object(forKey: key) as? Double ?? def
        value = min(max(v.rounded(), lo), hi)
        super.init()
    }
    // Arayüz elemanları yalnızca pencere kurulurken (tembel) oluşturulur
    lazy var slider: NSSlider = {
        let s = NSSlider(value: value, minValue: lo, maxValue: hi, target: self, action: #selector(sliderMoved))
        s.widthAnchor.constraint(equalToConstant: Layout.w).isActive = true
        return s
    }()
    lazy var field: NSTextField = {
        let f = NSTextField(string: String(Int(value)))
        f.alignment = .right; f.target = self; f.action = #selector(fieldEdited)
        f.widthAnchor.constraint(equalToConstant: 60).isActive = true
        return f
    }()
    lazy var view: NSStackView = {
        let t = NSTextField(labelWithString: title)
        t.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let s = NSStackView(views: [Layout.row([t, field]), slider])
        s.orientation = .vertical; s.alignment = .leading; s.spacing = 4
        return s
    }()

    private func apply(_ v: Double) {
        value = min(max(v.rounded(), lo), hi)
        slider.doubleValue = value; field.stringValue = String(Int(value))
        UserDefaults.standard.set(value, forKey: key)
    }
    @objc private func sliderMoved() { apply(slider.doubleValue) }
    @objc private func fieldEdited() { apply(Double(field.integerValue)) }
}

let moveSpeed   = Setting("moveSpeed", L("İmleç hızı", "Cursor speed"), 1, 40, 12)
let scrollSpeed = Setting("scrollSpeed", L("Tekerlek hızı", "Wheel speed"), 1, 80, 20)
let swipeV      = Setting("swipeAmountV2", L("Yukarı/aşağı kaydırma", "Swipe up/down"), 1, 1000, 120)
let swipeH      = Setting("swipeAmountHV2", L("Sağa/sola kaydırma", "Swipe left/right"), 1, 1000, 120)

// ---------- Tuş gönderme ----------
let hidSource = CGEventSource(stateID: .hidSystemState)   // tek kez oluşturulur, her olayda yeniden kurulmaz

// Ok/gezinme/F tuşları gerçek klavyede fn bayrağıyla gelir (Mission Control gibi kısayollar bunu bekler)
let fnKeys: Set<Int> = [123, 124, 125, 126, 115, 116, 117, 119, 121,
                        122, 120, 99, 118, 96, 97, 98, 100, 101, 109, 103, 111]

func postMedia(_ nx: Int, down: Bool) {
    let st = down ? 0xA : 0xB
    NSEvent.otherEvent(with: .systemDefined, location: .zero,
                       modifierFlags: NSEvent.ModifierFlags(rawValue: UInt(st << 8)), timestamp: 0,
                       windowNumber: 0, context: nil, subtype: 8,
                       data1: (nx << 16) | (st << 8), data2: -1)?.cgEvent?.post(tap: .cghidEventTap)
}

func postKey(_ code: Int, down: Bool, flags: CGEventFlags) {
    if code >= 1000 { postMedia(code - 1000, down: down); return }
    if modFlag[code] != nil {
        // Değiştirici tuşlar (⌘ ⇧ ⌥ ⌃ fn) gerçek klavyede "flagsChanged" olayıdır
        if let e = CGEvent(source: hidSource) {
            e.type = .flagsChanged
            e.setIntegerValueField(.keyboardEventKeycode, value: Int64(code))
            e.flags = flags
            e.post(tap: .cghidEventTap)
        }
        return
    }
    guard let e = CGEvent(keyboardEventSource: hidSource, virtualKey: CGKeyCode(code), keyDown: down) else { return }
    var f = flags
    if fnKeys.contains(code) { f.insert(.maskSecondaryFn) }
    e.flags = f
    e.post(tap: .cghidEventTap)
}

func performMapping(_ m: Mapping) {
    // En çok 3 tuş: sırayla basılır (değiştirici tuşlar basılı kalır), ters sırayla bırakılır
    let codes = [m.k1, m.k2, m.k3].compactMap { $0 }
    var flags: CGEventFlags = []
    var steps: [() -> Void] = []
    for c in codes {
        if let f = modFlag[c] { flags.insert(f) }
        let fl = flags
        steps.append { postKey(c, down: true, flags: fl) }
    }
    for c in codes.reversed() {
        if let f = modFlag[c] { flags.remove(f) }
        let fl = flags
        steps.append { postKey(c, down: false, flags: fl) }
    }
    for (i, st) in steps.enumerated() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.012 * Double(i), execute: st)
    }
}

// Üstteki menü çubuğunu otomatik gizle/göster (Sistem Ayarları'ndaki seçeneğin aynısı; ilk kullanımda Otomasyon izni sorar)
func toggleMenuBarAutoHide() {
    let src = """
    tell application "System Events"
        tell dock preferences
            set autohide menu bar to not autohide menu bar
        end tell
    end tell
    """
    var err: NSDictionary?
    NSAppleScript(source: src)?.executeAndReturnError(&err)
    if err != nil { NSSound(named: "Basso")?.play() }
}

// Uygulamayı yaygın klasörlerde ada göre bul (ör. "Nuvio" → /Applications/Nuvio.app)
func findApp(_ name: String) -> String? {
    for d in ["/Applications", NSHomeDirectory() + "/Applications", "/Applications/Utilities", "/System/Applications"] {
        let p = "\(d)/\(name).app"
        if FileManager.default.fileExists(atPath: p) { return p }
    }
    return NSWorkspace.shared.fullPath(forApplication: name)
}

func openApp(_ path: String) {
    NSWorkspace.shared.openApplication(at: URL(fileURLWithPath: path),
                                       configuration: NSWorkspace.OpenConfiguration()) { _, _ in }
}
func appName(_ path: String) -> String {
    URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
}

// ---------- Fare ----------
let mouseOptions: [(String, String)] = [
    ("", L("Klavye tuşu", "Keyboard key")),
    ("left", L("🖱 Sol tık", "🖱 Left click")), ("right", L("🖱 Sağ tık", "🖱 Right click")),
    ("middle", L("🖱 Orta tık", "🖱 Middle click")), ("double", L("🖱 Çift tık", "🖱 Double click")),
    ("back", L("🖱 Geri tuşu", "🖱 Back button")), ("forward", L("🖱 İleri tuşu", "🖱 Forward button")),
    ("triple", L("🖱 Üçlü tık", "🖱 Triple click")),
    ("button6", L("🖱 6. düğme", "🖱 Button 6")), ("button7", L("🖱 7. düğme", "🖱 Button 7")),
    ("leftHold", L("🖱 Sol tuşu basılı tut (sürükle)", "🖱 Hold left button (drag)")),
    ("rightHold", L("🖱 Sağ tuşu basılı tut", "🖱 Hold right button")),
    ("middleHold", L("🖱 Orta tuşu basılı tut", "🖱 Hold middle button")),
    ("scrollLeft", L("🖱 Tekerlek sola", "🖱 Wheel left")), ("scrollRight", L("🖱 Tekerlek sağa", "🖱 Wheel right")),
    ("scrollUp", L("🖱 Tekerlek yukarı", "🖱 Wheel up")), ("scrollDown", L("🖱 Tekerlek aşağı", "🖱 Wheel down")),
    ("videoNext", L("📱 Aşağı kaydır", "📱 Swipe down")), ("videoPrev", L("📱 Yukarı kaydır", "📱 Swipe up")),
    ("swipeRight", L("📱 Sağa kaydır", "📱 Swipe right")), ("swipeLeft", L("📱 Sola kaydır", "📱 Swipe left")),
    ("gesture", L("✍️ Hareket çiz", "✍️ Draw gesture")),
    ("moveUp", L("🖱 İmleç yukarı", "🖱 Cursor up")), ("moveDown", L("🖱 İmleç aşağı", "🖱 Cursor down")),
    ("moveLeft", L("🖱 İmleç sola", "🖱 Cursor left")), ("moveRight", L("🖱 İmleç sağa", "🖱 Cursor right")),
    ("menubar", L("🖥 Menü çubuğunu gizle/göster", "🖥 Hide/show menu bar")),
    ("app", L("🚀 Uygulama aç", "🚀 Open app"))
]

func cursorPos() -> CGPoint { CGEvent(source: nil)?.location ?? .zero }

// Ekran sınırları önbelleğe alınır; imleç her hareketinde (60 Hz) ekran listesi sorgulanmaz
var displayBounds = CGRect.null
func refreshDisplays() {
    var ids = [CGDirectDisplayID](repeating: 0, count: 16)
    var n: UInt32 = 0
    CGGetActiveDisplayList(16, &ids, &n)
    displayBounds = ids.prefix(Int(n)).reduce(CGRect.null) { $0.union(CGDisplayBounds($1)) }
}

func clampToDisplays(_ p: CGPoint) -> CGPoint {
    let all = displayBounds
    if all.isNull { return p }
    return CGPoint(x: min(max(p.x, all.minX), all.maxX - 1), y: min(max(p.y, all.minY), all.maxY - 1))
}

// Basılı tutulan fare tuşu (sürükleme için): "leftHold" / "rightHold" / "middleHold"
var heldMouse: String?
func mouseHold(_ kind: String, down: Bool) {
    let p = cursorPos()
    var downT = CGEventType.leftMouseDown, upT = CGEventType.leftMouseUp, btn = CGMouseButton.left
    switch kind {
    case "rightHold": downT = .rightMouseDown; upT = .rightMouseUp; btn = .right
    case "middleHold": downT = .otherMouseDown; upT = .otherMouseUp; btn = .center
    default: break
    }
    if down {
        if heldMouse != nil { return }
        heldMouse = kind
    } else {
        guard heldMouse == kind else { return }
        heldMouse = nil
    }
    CGEvent(mouseEventSource: hidSource, mouseType: down ? downT : upT, mouseCursorPosition: p, mouseButton: btn)?
        .post(tap: .cghidEventTap)
}

func moveCursor(dx: Double, dy: Double) {
    let old = cursorPos()
    let np = clampToDisplays(CGPoint(x: old.x + dx, y: old.y + dy))
    var mt = CGEventType.mouseMoved, mb = CGMouseButton.left
    switch heldMouse {                                     // tuş basılıyken hareket = sürükleme olayı
    case "leftHold": mt = .leftMouseDragged
    case "rightHold": mt = .rightMouseDragged; mb = .right
    case "middleHold": mt = .otherMouseDragged; mb = .center
    default: break
    }
    guard let e = CGEvent(mouseEventSource: hidSource, mouseType: mt, mouseCursorPosition: np, mouseButton: mb) else { return }
    e.setIntegerValueField(.mouseEventDeltaX, value: Int64(np.x - old.x))
    e.setIntegerValueField(.mouseEventDeltaY, value: Int64(np.y - old.y))
    e.post(tap: .cghidEventTap)
}

func mouseClick(_ kind: String) {
    let p = cursorPos()
    var downT = CGEventType.leftMouseDown, upT = CGEventType.leftMouseUp, btn = CGMouseButton.left
    switch kind {
    case "right": downT = .rightMouseDown; upT = .rightMouseUp; btn = .right
    case "middle": downT = .otherMouseDown; upT = .otherMouseUp; btn = .center
    case "back": downT = .otherMouseDown; upT = .otherMouseUp; btn = CGMouseButton(rawValue: 3) ?? .center
    case "forward": downT = .otherMouseDown; upT = .otherMouseUp; btn = CGMouseButton(rawValue: 4) ?? .center
    case "button6": downT = .otherMouseDown; upT = .otherMouseUp; btn = CGMouseButton(rawValue: 5) ?? .center
    case "button7": downT = .otherMouseDown; upT = .otherMouseUp; btn = CGMouseButton(rawValue: 6) ?? .center
    default: break
    }
    let times = (kind == "double") ? 2 : (kind == "triple") ? 3 : 1
    for i in 1...times {
        for t in [downT, upT] {
            if let e = CGEvent(mouseEventSource: hidSource, mouseType: t, mouseCursorPosition: p, mouseButton: btn) {
                e.setIntegerValueField(.mouseEventClickState, value: Int64(i))
                e.setIntegerValueField(.mouseEventButtonNumber, value: Int64(btn.rawValue))
                e.post(tap: .cghidEventTap)
            }
        }
    }
}

func mouseScroll(_ amount: Int32) {
    CGEvent(scrollWheelEvent2Source: hidSource, units: .pixel,
            wheelCount: 1, wheel1: amount, wheel2: 0, wheel3: 0)?.post(tap: .cghidEventTap)
}

var lastSwipe = Date.distantPast

func mouseScrollH(_ amount: Int32) {
    guard let e = CGEvent(scrollWheelEvent2Source: hidSource, units: .pixel,
                          wheelCount: 2, wheel1: 0, wheel2: amount, wheel3: 0) else { return }
    e.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
    e.setIntegerValueField(.scrollWheelEventPointDeltaAxis2, value: Int64(amount))
    e.setIntegerValueField(.scrollWheelEventDeltaAxis2, value: Int64(amount))
    e.post(tap: .cghidEventTap)
}

// ---------- Çizilen hareket (touchpad alanı) ----------
// Kayıt: [dx, dy, t] — ilk noktaya göre ekran yönünde (y aşağı), t saniye
func playGesture(_ g: [[Double]]) {
    guard g.count >= 2, g.allSatisfy({ $0.count == 3 }) else { return }
    let now = Date()
    if now.timeIntervalSince(lastSwipe) < 0.5 { return }
    lastSwipe = now
    let p0 = cursorPos()
    let total = max(g[g.count - 1][2], 0.001)
    let k = min(1.0, 0.45 / total)           // çok yavaş çizilen hareketi hızlandır (fiske gibi çalışsın)
    let post: (CGEventType, CGPoint) -> Void = { type, pt in
        CGEvent(mouseEventSource: hidSource, mouseType: type, mouseCursorPosition: pt, mouseButton: .left)?
            .post(tap: .cghidEventTap)
    }
    post(.leftMouseDown, p0)
    var endPt = p0
    for i in 1..<g.count {
        let q = g[i]
        let pt = clampToDisplays(CGPoint(x: p0.x + q[0], y: p0.y + q[1]))
        endPt = pt
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02 + q[2] * k + Double(i) * 0.0005) { post(.leftMouseDragged, pt) }
    }
    let end = 0.02 + total * k + Double(g.count) * 0.0005
    DispatchQueue.main.asyncAfter(deadline: .now() + end + 0.02) { post(.leftMouseUp, endPt) }
    DispatchQueue.main.asyncAfter(deadline: .now() + end + 0.06) { CGWarpMouseCursorPosition(p0) } // imleç yerine dönsün
}

final class GesturePad: NSView {
    var points: [[Double]] = []
    var viewPath: [NSPoint] = []
    var times: [Double] = []
    var t0 = Date()
    override var mouseDownCanMoveWindow: Bool { false }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    func load(_ g: [[Double]]) {
        points = g
        let xs = g.map { $0[0] }, ys = g.map { -$0[1] }
        let cx = ((xs.min() ?? 0) + (xs.max() ?? 0)) / 2, cy = ((ys.min() ?? 0) + (ys.max() ?? 0)) / 2
        viewPath = zip(xs, ys).map { NSPoint(x: Double(bounds.midX) + $0 - cx, y: Double(bounds.midY) + $1 - cy) }
        needsDisplay = true
    }
    override func mouseDown(with ev: NSEvent) {
        viewPath = [convert(ev.locationInWindow, from: nil)]
        times = [0]; t0 = Date(); points = []
        needsDisplay = true
    }
    override func mouseDragged(with ev: NSEvent) {
        let p = convert(ev.locationInWindow, from: nil)
        viewPath.append(NSPoint(x: min(max(p.x, 0), bounds.maxX), y: min(max(p.y, 0), bounds.maxY)))
        times.append(Date().timeIntervalSince(t0))
        needsDisplay = true
    }
    override func mouseUp(with ev: NSEvent) {
        var len = 0.0
        for i in 1..<max(1, viewPath.count) { len += Double(hypot(viewPath[i].x - viewPath[i-1].x, viewPath[i].y - viewPath[i-1].y)) }
        guard viewPath.count >= 2, len >= 8 else { viewPath = []; points = []; needsDisplay = true; return }
        var idx = Array(0..<viewPath.count)
        if idx.count > 60 {
            let step = Double(idx.count - 1) / 59.0
            idx = (0..<60).map { Int((Double($0) * step).rounded()) }
        }
        let o = viewPath[0]
        points = idx.map { [Double(viewPath[$0].x - o.x), -Double(viewPath[$0].y - o.y), times[$0]] }
        viewPath = idx.map { viewPath[$0] }
        needsDisplay = true
    }
    override func draw(_ r: NSRect) {
        let bg = NSBezierPath(roundedRect: bounds.insetBy(dx: 1.5, dy: 1.5), xRadius: 18, yRadius: 18)
        NSColor.controlBackgroundColor.setFill(); bg.fill()
        NSColor.tertiaryLabelColor.setStroke(); bg.lineWidth = 2; bg.stroke()
        if viewPath.count < 2 {
            let t = L("Fareyi basılı tutup sürükleyerek hareketi çiz", "Hold the mouse button and drag to draw the gesture") as NSString
            let at: [NSAttributedString.Key: Any] = [.font: NSFont.systemFont(ofSize: 14), .foregroundColor: NSColor.secondaryLabelColor]
            let sz = t.size(withAttributes: at)
            t.draw(at: NSPoint(x: bounds.midX - sz.width / 2, y: bounds.midY - sz.height / 2), withAttributes: at)
            return
        }
        let path = NSBezierPath()
        path.move(to: viewPath[0]); for p in viewPath.dropFirst() { path.line(to: p) }
        path.lineWidth = 5; path.lineCapStyle = .round; path.lineJoinStyle = .round
        NSColor.controlAccentColor.setStroke(); path.stroke()
        NSColor.systemGreen.setFill()
        NSBezierPath(ovalIn: NSRect(x: viewPath[0].x - 7, y: viewPath[0].y - 7, width: 14, height: 14)).fill()
        NSColor.systemRed.setFill()
        let e = viewPath[viewPath.count - 1]
        NSBezierPath(ovalIn: NSRect(x: e.x - 7, y: e.y - 7, width: 14, height: 14)).fill()
    }
}

// TikTok / Instagram Reels gibi videoları tek vuruşta kaydırır (bir basış = bir video)
enum SwipeDir { case down, up, right, left }
func swipe(_ dir: SwipeDir) {
    let now = Date()
    if now.timeIntervalSince(lastSwipe) < 0.45 { return } // animasyon bitmeden ikinci kaydırmayı yok say
    lastSwipe = now
    let vertical = (dir == .down || dir == .up)
    let total = max(1, Int((vertical ? swipeV : swipeH).value))
    let steps = min(8, total)                      // 1 piksel gibi çok küçük değerler de uygulanabilsin
    let base = total / steps, extra = total % steps
    // aşağı/sağa kaydır: içerik ilerler (negatif), yukarı/sola kaydır: geri döner (pozitif)
    let sign: Int32 = (dir == .down || dir == .right) ? -1 : 1
    for i in 0..<steps {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.012 * Double(i)) {
            let amt = sign * Int32(base + (i < extra ? 1 : 0))
            if vertical { mouseScroll(amt) } else { mouseScrollH(amt) }
        }
    }
}

// Tuş basılı tutulduğu sürece imleci/tekerleği sürekli çalıştırır (kademeli hızlanma ile)
enum Hold {
    struct Item { var action: String; var start: Date; var last: Date }
    static var items: [String: Item] = [:]
    static var timer: Timer?

    static func press(_ k: String, _ a: String) {
        if items[k] != nil { items[k]?.last = Date(); return }
        items[k] = Item(action: a, start: Date(), last: Date())
        tick()
        if timer == nil {
            let t = Timer(timeInterval: 1.0 / 60.0, repeats: true) { _ in Hold.tick() }
            RunLoop.main.add(t, forMode: .common)
            timer = t
        }
    }
    static func release(_ k: String) {
        items[k] = nil
        if items.isEmpty { stop() }
    }
    static func stop() { items = [:]; timer?.invalidate(); timer = nil }

    // Aynı anda basılı birden fazla yön birleştirilir: yukarı + sağ = sağ üst çapraz
    static func tick() {
        let now = Date()
        for (k, it) in items where now.timeIntervalSince(it.last) > 3 { items[k] = nil }   // bırakma sinyali kaçarsa güvenlik
        if items.isEmpty { stop(); return }
        var dx = 0.0, dy = 0.0, sv = 0, sh = 0
        for it in items.values {
            let f = 0.35 + 0.65 * min(1, now.timeIntervalSince(it.start) / 0.7)
            let v = max(1, moveSpeed.value * f)
            let sc = Int(max(1, scrollSpeed.value * f))
            switch it.action {
            case "moveUp": dy -= v
            case "moveDown": dy += v
            case "moveLeft": dx -= v
            case "moveRight": dx += v
            case "scrollUp": sv += sc
            case "scrollDown": sv -= sc
            case "scrollLeft": sh += sc
            case "scrollRight": sh -= sc
            default: break
            }
        }
        if dx != 0 && dy != 0 { dx *= 0.7071; dy *= 0.7071 }      // çaprazda hız aynı kalsın
        if dx != 0 || dy != 0 { moveCursor(dx: dx, dy: dy) }
        if sv != 0 { mouseScroll(Int32(sv)) }
        if sh != 0 { mouseScrollH(Int32(sh)) }
    }
}

// ---------- Kumanda dinleme (HID) ----------
var onHID: ((String, Int, Int, Bool) -> Void)?
var onDevice: ((String) -> Void)?
var hidManager: IOHIDManager?
var activeBox: KeyBox?

// Cihaz adı/üretici bilgisi cihaz başına bir kez okunur (her tuş olayında IOKit sorgusu yapılmaz)
struct DevInfo { let name: String; let ignored: Bool }
// Xbox kolunun macOS'ta gösterdiği düzen (yazılım sürümüne göre iki farklı HID düzeni var)
struct PadLayout { var oldButtons: Bool; var oldAxes: Bool }
var padLayouts: [String: PadLayout] = [:]
var devInfo: [UnsafeMutableRawPointer: DevInfo] = [:]

func info(_ dev: IOHIDDevice) -> DevInfo {
    let key = Unmanaged.passUnretained(dev).toOpaque()
    if let i = devInfo[key] { return i }
    let vendor = IOHIDDeviceGetProperty(dev, kIOHIDVendorIDKey as CFString) as? Int ?? 0
    let i = DevInfo(name: IOHIDDeviceGetProperty(dev, kIOHIDProductKey as CFString) as? String ?? "Bilinmeyen",
                    ignored: vendor == 0x05AC || vendor == 0x004C)   // Apple cihazları yok sayılır
    devInfo[key] = i
    // Gamepad mi? (D-pad + en az 8 düğme) → düzeni öğren
    let els = (IOHIDDeviceCopyMatchingElements(dev, nil, IOOptionBits(kIOHIDOptionsTypeNone)) as? [IOHIDElement]) ?? []
    var maxBtn = 0, sim = false, hat = false
    for e in els {
        let pg = Int(IOHIDElementGetUsagePage(e)), us = Int(IOHIDElementGetUsage(e))
        if pg == 0x09 { maxBtn = max(maxBtn, us) }
        if pg == 0x02 && us == 0xC4 { sim = true }
        if pg == 0x01 && us == 0x39 { hat = true }
    }
    let low = i.name.lowercased()
    if !i.ignored && hat && maxBtn >= 8 && (low.contains("xbox") || low.contains("controller")) {
        padLayouts[i.name] = PadLayout(oldButtons: maxBtn >= 13, oldAxes: sim)
    }
    return i
}

// ---------- Oyun kolu (Xbox vb.) ----------
// Düğmeler (sayfa 0x09) doğrudan geçer. D-pad (hat) ve analog eksenler/tetikler,
// sahte "dijital" tuşlara çevrilir (sayfa 0x01, kullanım 0x100+).
var padState: [String: Bool] = [:]
func padEmit(_ d: DevInfo, _ devKey: UnsafeMutableRawPointer, _ usage: Int, _ down: Bool) {
    let k = "\(devKey)|\(usage)"
    if (padState[k] ?? false) == down { return }
    padState[k] = down
    onHID?(d.name, 0x01, usage, down)
}
func handleGamepad(_ el: IOHIDElement, _ value: IOHIDValue, _ d: DevInfo) {
    let page = Int(IOHIDElementGetUsagePage(el)), usage = Int(IOHIDElementGetUsage(el))
    let dk = Unmanaged.passUnretained(IOHIDElementGetDevice(el)).toOpaque()
    let v = IOHIDValueGetIntegerValue(value)
    let lo = IOHIDElementGetLogicalMin(el), hi = IOHIDElementGetLogicalMax(el)
    if page == 0x01 && usage == 0x39 {                      // D-pad (hat switch)
        var up = false, right = false, down = false, left = false
        if v >= lo && v <= hi && hi - lo == 7 {
            let i = Int(v - lo)                             // 0=K 1=KD 2=D 3=GD 4=G 5=GB 6=B 7=KB
            up = [0, 1, 7].contains(i); right = [1, 2, 3].contains(i)
            down = [3, 4, 5].contains(i); left = [5, 6, 7].contains(i)
        }
        padEmit(d, dk, 0x100, up); padEmit(d, dk, 0x101, right)
        padEmit(d, dk, 0x102, down); padEmit(d, dk, 0x103, left)
        return
    }
    guard hi > lo else { return }
    let span = Double(hi - lo)
    if page == 0x01 && (0x30...0x35).contains(usage) {      // X Y Z Rx Ry Rz
        let base = 0x110 + (usage - 0x30) * 2
        // İlk görülen değer "boşta" konumudur: min'e yakınsa tetik gibi tek yönlü eksendir
        let rk = "\(dk)|rest|\(usage)"
        let n01 = Double(v - lo) / span
        if padState[rk] == nil { padState[rk] = n01 < 0.1 }
        if padState[rk] == true {
            let was = padState["\(dk)|\(base + 1)"] ?? false
            padEmit(d, dk, base + 1, was ? n01 > 0.3 : n01 > 0.6)
        } else {
            let n = n01 * 2 - 1                              // -1 … +1
            let wasNeg = padState["\(dk)|\(base)"] ?? false, wasPos = padState["\(dk)|\(base + 1)"] ?? false
            padEmit(d, dk, base, wasNeg ? n < -0.4 : n < -0.7)
            padEmit(d, dk, base + 1, wasPos ? n > 0.4 : n > 0.7)
        }
    } else if page == 0x02 && (usage == 0xC4 || usage == 0xC5) {   // gaz / fren (tetikler)
        let n = Double(v - lo) / span
        let u = usage == 0xC4 ? 0x120 : 0x121
        let was = padState["\(dk)|\(u)"] ?? false
        padEmit(d, dk, u, was ? n > 0.3 : n > 0.6)
    }
}

// ---------- Aç/kapat kombinasyonu + arka plan dinleyicisi ----------
// Kombinasyon: birlikte basılı tutulacak kumanda tuşları ("cihaz|sayfa|kullanım" listesi).
// Arka plan dinleyicisi (--daemon) oturum açılışında başlar; uygulama kapalıysa açar, açıksa kapatır.
var comboKeys: Set<String> = Set(UserDefaults.standard.stringArray(forKey: "toggleCombo") ?? [])
var comboHeld = Set<String>()
var comboFired = false
func comboFeed(_ base: String, _ down: Bool, _ fire: () -> Void) {
    guard comboKeys.contains(base) else { return }
    if down {
        comboHeld.insert(base)
        if comboHeld == comboKeys && !comboFired { comboFired = true; fire() }
    } else {
        comboHeld.remove(base); comboFired = false
    }
}

let daemonLabel = "com.example.kumandamac.daemon"
var daemonPlistURL: URL { FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/LaunchAgents/\(daemonLabel).plist") }
var guiPidURL: URL {
    let d = FileManager.default.homeDirectoryForCurrentUser.appendingPathComponent("Library/Application Support/MacRemote")
    try? FileManager.default.createDirectory(at: d, withIntermediateDirectories: true)
    return d.appendingPathComponent("gui.pid")
}
func writeGUIPid() { try? "\(getpid())".write(to: guiPidURL, atomically: true, encoding: .utf8) }
func removeGUIPid() { try? FileManager.default.removeItem(at: guiPidURL) }
func runningGUI() -> NSRunningApplication? {
    guard let s = try? String(contentsOf: guiPidURL, encoding: .utf8),
          let pid = Int32(s.trimmingCharacters(in: .whitespacesAndNewlines)), pid != getpid(),
          let a = NSRunningApplication(processIdentifier: pid),
          a.bundleIdentifier == Bundle.main.bundleIdentifier, !a.isTerminated else { return nil }
    return a
}

func launchctl(_ args: [String]) {
    let p = Process()
    p.executableURL = URL(fileURLWithPath: "/bin/launchctl"); p.arguments = args
    p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
    try? p.run(); p.waitUntilExit()
}
func installDaemon(force: Bool = false) {
    guard let exe = Bundle.main.executablePath else { return }
    let plist: [String: Any] = ["Label": daemonLabel, "ProgramArguments": [exe, "--daemon"],
                                "RunAtLoad": true, "KeepAlive": true, "ProcessType": "Background",
                                "AbandonProcessGroup": true]
    guard let data = try? PropertyListSerialization.data(fromPropertyList: plist, format: .xml, options: 0) else { return }
    if !force, (try? Data(contentsOf: daemonPlistURL)) == data { return }     // zaten güncel
    try? FileManager.default.createDirectory(at: daemonPlistURL.deletingLastPathComponent(), withIntermediateDirectories: true)
    try? data.write(to: daemonPlistURL)
    let dom = "gui/\(getuid())"
    launchctl(["bootout", "\(dom)/\(daemonLabel)"])
    launchctl(["bootstrap", dom, daemonPlistURL.path])
}
func uninstallDaemon() {
    launchctl(["bootout", "gui/\(getuid())/\(daemonLabel)"])
    try? FileManager.default.removeItem(at: daemonPlistURL)
}

// Dinleyici: uygulama açıksa kapatır, kapalıysa açar
func toggleGUI() {
    if let a = runningGUI() {
        NSSound(named: "Bottle")?.play()
        a.terminate()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { if !a.isTerminated { a.forceTerminate() } }
    } else {
        NSSound(named: "Pop")?.play()
        let c = NSWorkspace.OpenConfiguration()
        c.createsNewApplicationInstance = true     // dinleyici aynı uygulama paketi; yeni örnek başlat
        NSWorkspace.shared.openApplication(at: Bundle.main.bundleURL, configuration: c) { _, _ in }
    }
}
func runDaemon() -> Never {
    let app = NSApplication.shared
    app.setActivationPolicy(.prohibited)
    onHID = { dev, page, usage, down in comboFeed("\(dev)|\(page)|\(usage)", down) { toggleGUI() } }
    _ = startHID()
    Timer.scheduledTimer(withTimeInterval: 2, repeats: true) { _ in      // kombinasyon değişirse yeniden oku
        comboKeys = Set(UserDefaults.standard.stringArray(forKey: "toggleCombo") ?? [])
    }
    app.run()
    exit(0)
}

func startHID() -> IOReturn {
    let hid = IOHIDManagerCreate(kCFAllocatorDefault, IOOptionBits(kIOHIDOptionsTypeNone))
    IOHIDManagerSetDeviceMatching(hid, nil)
    IOHIDManagerRegisterInputValueCallback(hid, { _, _, _, value in
        let el = IOHIDValueGetElement(value)
        let page = Int(IOHIDElementGetUsagePage(el))
        let usage = Int(IOHIDElementGetUsage(el))
        guard page == 0x07 || page == 0x0C || page == 0x09 || page == 0x01 || page == 0x02,
              usage > 0, usage < 0xFFFF else { return }
        let d = info(IOHIDElementGetDevice(el))
        if d.ignored { return }
        if page == 0x01 || page == 0x02 { handleGamepad(el, value, d); return }
        onHID?(d.name, page, usage, IOHIDValueGetIntegerValue(value) != 0)
    }, nil)
    IOHIDManagerRegisterDeviceMatchingCallback(hid, { _, _, _, dev in
        let d = info(dev)
        if !d.ignored { onDevice?(d.name) }
    }, nil)
    IOHIDManagerRegisterDeviceRemovalCallback(hid, { _, _, _, dev in
        devInfo[Unmanaged.passUnretained(dev).toOpaque()] = nil
    }, nil)
    IOHIDManagerScheduleWithRunLoop(hid, CFRunLoopGetMain(), CFRunLoopMode.defaultMode.rawValue)
    let r = IOHIDManagerOpen(hid, IOOptionBits(kIOHIDOptionsTypeNone))
    hidManager = hid
    return r
}

// ---------- Tuş kutusu ----------
final class KeyBox: NSButton {
    var code: Int? { didSet { refresh() } }
    var onChange: ((Int?) -> Void)?
    override init(frame f: NSRect) {
        super.init(frame: f)
        bezelStyle = .rounded; controlSize = .small; font = .systemFont(ofSize: 11)
        lineBreakMode = .byTruncatingTail
        target = self; action = #selector(begin)
        widthAnchor.constraint(equalToConstant: 62).isActive = true
        refresh()
    }
    required init?(coder: NSCoder) { fatalError() }
    func refresh() {
        title = code.map { keyShort($0) } ?? "–"
        toolTip = code.map { keyName($0) } ?? L("Boş – tıkla ve bir tuşa bas", "Empty – click, then press a key")
    }
    @objc func begin() { activeBox?.refresh(); activeBox = self; title = "…" }
    func set(_ c: Int) { code = c; onChange?(c) }
}

// ---------- Satır (kompakt: kod + 3 tuş kutusu tek satırda) ----------
final class Row {
    let device: String, page: Int, usage: Int
    let layer: Int
    var mouse: String?
    var gesture: [[Double]]? { didSet { refreshTitles() } }
    var appPath: String? { didSet { refreshTitles() } }
    let label: NSTextField
    let more = NSPopUpButton(frame: .zero, pullsDown: true)     // fare / kaydırma / uygulama eylemleri
    let appBtn = NSButton(title: "", target: nil, action: nil)
    let gestureBtn = NSButton(title: "", target: nil, action: nil)
    let b1 = KeyBox(frame: .zero), b2 = KeyBox(frame: .zero), b3 = KeyBox(frame: .zero)
    let del = NSButton(title: "✕", target: nil, action: nil)
    let mouseLbl = NSTextField(labelWithString: "")
    let keys: NSStackView
    let view: NSStackView
    var key: String { "\(device)|\(page)|\(usage)|\(layer)" }
    var isEmpty: Bool { b1.code == nil && b2.code == nil && b3.code == nil && mouse == nil }

    init(device: String, page: Int, usage: Int, k1: Int?, k2: Int?, k3: Int? = nil, mouse: String? = nil, appPath: String? = nil, layer: Int = 0, gesture: [[Double]]? = nil) {
        self.device = device; self.page = page; self.usage = usage; self.mouse = mouse; self.layer = layer
        let lbl = NSTextField(labelWithString: codeLabel(page, usage))
        lbl.font = .monospacedSystemFont(ofSize: 11, weight: .medium)
        lbl.toolTip = "\(device) · \(sourceName(page, usage))"
        lbl.widthAnchor.constraint(equalToConstant: 46).isActive = true
        label = lbl
        del.bezelStyle = .rounded; del.controlSize = .small
        del.toolTip = L("Sil", "Delete")
        del.widthAnchor.constraint(equalToConstant: 24).isActive = true
        b1.code = k1; b2.code = k2; b3.code = k3
        more.controlSize = .small
        more.addItem(withTitle: "⋯")
        for (i, o) in mouseOptions.enumerated() { more.addItem(withTitle: o.1); more.lastItem?.tag = i }
        more.toolTip = L("Fare / kaydırma / uygulama eylemi", "Mouse / swipe / app action")
        more.widthAnchor.constraint(equalToConstant: 42).isActive = true
        for b in [appBtn, gestureBtn] { b.bezelStyle = .rounded; b.controlSize = .small
            b.widthAnchor.constraint(equalToConstant: Layout.w).isActive = true }
        mouseLbl.font = .systemFont(ofSize: 11); mouseLbl.textColor = .secondaryLabelColor
        keys = NSStackView(views: [b1, b2, b3]); keys.spacing = 4
        let line = Layout.row([lbl, keys, more, del], spacing: 4)
        view = NSStackView(views: [line, mouseLbl, appBtn, gestureBtn])
        view.orientation = .vertical; view.alignment = .leading; view.spacing = 4
        self.appPath = appPath
        self.gesture = gesture
        refreshTitles()
        updateVisibility()
    }
    func refreshTitles() {
        gestureBtn.title = gesture.map { "✍️ " + L("Hareket kayıtlı (\($0.count) nokta) – değiştir", "Gesture saved (\($0.count) points) – change") }
            ?? L("✍️ Hareket çiz…", "✍️ Draw gesture…")
        appBtn.title = appPath.map { "🚀 " + appName($0) } ?? L("Uygulama seç…", "Choose app…")
    }
    func updateVisibility() {
        keys.isHidden = (mouse != nil)
        let plain = mouse != nil && mouse != "app" && mouse != "gesture"
        mouseLbl.isHidden = !plain
        if plain, let o = mouseOptions.first(where: { $0.0 == mouse }) { mouseLbl.stringValue = o.1 }
        appBtn.isHidden = (mouse != "app")
        gestureBtn.isHidden = (mouse != "gesture")
    }
    func flash() {
        label.textColor = .systemGreen
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.label.textColor = .labelColor }
    }
}

// ---------- Uygulama ----------
final class AppDelegate: NSObject, NSApplicationDelegate, NSWindowDelegate {
    var win: NSWindow!
    var statusItem: NSStatusItem!
    let perm = Layout.text("", size: 11, color: .labelColor)
    let last = Layout.text(L("Atama kapalı. Yalnızca atanmış tuşlar çalışır.", "Assigning is off. Only assigned keys work."))
    let list = NSStackView()
    var rows: [Row] = []
    var table: [String: Mapping] = [:]
    var assigning = false
    var editLayer = 0
    var layerKey: String? = nil   // profil tuşu kaldırıldı (tek profil)
    var profile = 0                      // 0, 1, 2 -> Profil 1, 2, 3
    let profileCount = 1
    var pickingLayer = false
    var recordingCombo = false
    var comboAcc = Set<String>(), comboDown = Set<String>()
    let comboBtn = NSButton(title: "", target: nil, action: nil)
    let comboClear = NSButton(title: "✕", target: nil, action: nil)
    let padDefaultsBtn = NSButton(title: L("Xbox varsayılan", "Xbox defaults"), target: nil, action: nil)
    let daemonChk = NSButton(checkboxWithTitle: L("Arka planda dinle (açılışta başlat)", "Listen in background (start at login)"), target: nil, action: nil)
    var daemonEnabled: Bool { UserDefaults.standard.bool(forKey: "daemonEnabled") }
    var lastProfileSwitch = Date.distantPast
    var lastHide = Date.distantPast
    var busy = false                     // diyalog açıkken pencere gizlenmesin
    var hidErr: IOReturn = 0
    let profLbl = NSTextField(labelWithString: L("Aktif profil: Profil 1", "Active profile: Profile 1"))
    let layerBtn = NSButton(title: L("Profil tuşu: Seç…", "Profile key: Choose…"), target: nil, action: nil)
    let layerClear = NSButton(title: "✕", target: nil, action: nil)
    let seg = NSSegmentedControl(labels: [L("Profil 1", "Profile 1"), L("Profil 2", "Profile 2"), L("Profil 3", "Profile 3")], trackingMode: .selectOne, target: nil, action: nil)
    let assignBtn = NSButton(title: L("▶︎ Atamayı başlat", "▶︎ Start assigning"), target: nil, action: nil)
    let popup = NSPopUpButton(frame: .zero, pullsDown: false)
    var devices: [String] = []
    var selected: String? = UserDefaults.standard.string(forKey: "device")

    // Xbox varsayılan atamaları: tuşlar kullanıcının istediği gibi hazır gelir
    func padDefaults(_ l: PadLayout) -> [(Int, Int, [Int], String?)] {
        let o = l.oldButtons
        var d: [(Int, Int, [Int], String?)] = [
            (0x09, 1, [36], nil),                       // A → Enter
            (0x09, 2, [53], nil),                       // B → Esc
            (0x09, o ? 4 : 3, [1007], nil),             // X → Sessiz
            (0x09, o ? 5 : 4, [], "forward"),           // Y → fare ileri tuşu
            (0x09, o ? 12 : 8, [1002], nil),            // Start (Menü) → Parlaklık +
            (0x09, o ? 11 : 7, [1003], nil),            // Select (Görünüm) → Parlaklık −
            (0x09, o ? 8 : 6, [], "left"),              // R (RB) → sol tık
            (0x09, o ? 7 : 5, [], "right"),             // L (LB) → sağ tık
            (0x09, o ? 15 : 10, [], "back"),            // R3 (sağ çubuğa bas) → fare geri tuşu
            (0x09, o ? 14 : 9, [59, 55, 3], nil),       // L3 (sol çubuğa bas) → ⌃ ⌘ F
            (0x0C, 0xB2, [], "app"),                    // Paylaş (Share) tuşu → Nuvio uygulamasını aç
            (0x01, 0x100, [126], nil), (0x01, 0x102, [125], nil),       // D-pad → yön tuşları
            (0x01, 0x103, [123], nil), (0x01, 0x101, [124], nil),
            (0x01, 0x110, [], "scrollLeft"), (0x01, 0x111, [], "scrollRight"),   // sol çubuk → kaydırma
            (0x01, 0x112, [], "scrollUp"), (0x01, 0x113, [], "scrollDown")
        ]
        if l.oldAxes {      // sağ çubuk Z/Rz, tetikler gaz/fren
            d += [(0x01, 0x114, [], "moveLeft"), (0x01, 0x115, [], "moveRight"),
                  (0x01, 0x11A, [], "moveUp"), (0x01, 0x11B, [], "moveDown"),
                  (0x01, 0x120, [1000], nil), (0x01, 0x121, [1001], nil)]
        } else {            // sağ çubuk Rx/Ry, tetikler Z/Rz
            d += [(0x01, 0x116, [], "moveLeft"), (0x01, 0x117, [], "moveRight"),
                  (0x01, 0x118, [], "moveUp"), (0x01, 0x119, [], "moveDown"),
                  (0x01, 0x11B, [1000], nil), (0x01, 0x115, [1001], nil)]
        }
        return d
    }

    func seedPad(_ name: String, force: Bool) {
        guard let l = padLayouts[name] else { return }
        let flag = "padSeeded.\(name)"
        if !force {
            if UserDefaults.standard.bool(forKey: flag) { return }
            UserDefaults.standard.set(true, forKey: flag)
            if rows.contains(where: { $0.device == name }) { return }     // kullanıcının atamaları varsa dokunma
        } else {
            for r in rows where r.device == name && r.layer == 0 {
                list.removeArrangedSubview(r.view); r.view.removeFromSuperview()
            }
            rows.removeAll { $0.device == name && $0.layer == 0 }
        }
        for (pg, us, ks, mouse) in padDefaults(l) {
            addRow(Row(device: name, page: pg, usage: us, k1: ks.first, k2: ks.count > 1 ? ks[1] : nil,
                       k3: ks.count > 2 ? ks[2] : nil, mouse: mouse,
                       appPath: mouse == "app" ? findApp("Nuvio") : nil, layer: 0), filter: false)
        }
        commit(); applyFilter()
    }

    @objc func loadPadDefaults() {
        guard !padLayouts.isEmpty else {
            last.stringValue = L("Önce Xbox kolunu Bluetooth ile bağla.", "Connect the Xbox controller first.")
            return
        }
        for n in padLayouts.keys { seedPad(n, force: true) }
        last.stringValue = L("Xbox varsayılan atamaları yüklendi.", "Xbox default mappings loaded.")
    }

    func addDevice(_ name: String) {
        seedPad(name, force: false)
        guard !devices.contains(name) else { return }
        devices.append(name)
        popup.addItem(withTitle: name)
        if selected == nil && name.contains("Xiaomi") { selected = name; UserDefaults.standard.set(name, forKey: "device") }
        if name == selected { popup.selectItem(withTitle: name) }
        applyFilter()
    }

    @objc func deviceChanged() {
        selected = popup.indexOfSelectedItem == 0 ? nil : popup.titleOfSelectedItem
        UserDefaults.standard.set(selected, forKey: "device")
        applyFilter()
    }

    func applyFilter() {
        for r in rows { r.view.isHidden = (selected != nil && r.device != selected) || r.layer != editLayer }
    }

    func clearEmpty() {
        for r in rows where r.isEmpty {
            list.removeArrangedSubview(r.view); r.view.removeFromSuperview()
        }
        rows.removeAll { $0.isEmpty }
    }

    // ---- Pencere (varsayılan 350x700) ----
    func buildUI() {
        let title = NSTextField(labelWithString: "Mac Remote")
        title.font = .systemFont(ofSize: 15, weight: .semibold)
        title.setContentHuggingPriority(.defaultLow, for: .horizontal)
        let exitBtn = NSButton(title: L("Çıkış", "Quit"), target: NSApplication.shared, action: #selector(NSApplication.terminate(_:)))
        exitBtn.bezelStyle = .rounded
        exitBtn.setContentHuggingPriority(.required, for: .horizontal)

        popup.addItem(withTitle: L("Tüm cihazlar (Apple hariç)", "All devices (except Apple)"))
        popup.target = self; popup.action = #selector(deviceChanged)
        let devLbl = NSTextField(labelWithString: L("Cihaz:", "Device:"))
        devLbl.setContentHuggingPriority(.required, for: .horizontal)
        popup.setContentHuggingPriority(.defaultLow, for: .horizontal)

        assignBtn.target = self; assignBtn.action = #selector(toggleAssign)
        assignBtn.bezelStyle = .rounded
        assignBtn.widthAnchor.constraint(equalToConstant: 135).isActive = true
        layerBtn.target = self; layerBtn.action = #selector(pickLayerTapped)
        layerBtn.bezelStyle = .rounded; layerBtn.lineBreakMode = .byTruncatingTail
        layerBtn.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        layerClear.target = self; layerClear.action = #selector(clearLayer)
        layerClear.bezelStyle = .rounded; layerClear.toolTip = L("Profil tuşunu kaldır", "Remove profile key")
        layerClear.widthAnchor.constraint(equalToConstant: 34).isActive = true
        seg.target = self; seg.action = #selector(segChanged)
        seg.selectedSegment = 0; seg.segmentDistribution = .fillEqually
        seg.widthAnchor.constraint(equalToConstant: Layout.w).isActive = true
        updateLayerUI()
        comboBtn.target = self; comboBtn.action = #selector(pickComboTapped)
        comboBtn.bezelStyle = .rounded; comboBtn.lineBreakMode = .byTruncatingTail
        comboBtn.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        comboClear.target = self; comboClear.action = #selector(clearCombo)
        comboClear.bezelStyle = .rounded; comboClear.toolTip = L("Kombinasyonu kaldır", "Remove combo")
        comboClear.widthAnchor.constraint(equalToConstant: 34).isActive = true
        daemonChk.target = self; daemonChk.action = #selector(daemonToggled)
        daemonChk.font = .systemFont(ofSize: 11)
        daemonChk.state = daemonEnabled ? .on : .off
        daemonChk.toolTip = L("Uygulama kapalıyken de kombinasyonu dinler: kapalıysa açar, açıksa kapatır.",
                              "Keeps listening while the app is closed: opens it if closed, quits it if open.")
        updateComboUI()
        padDefaultsBtn.target = self; padDefaultsBtn.action = #selector(loadPadDefaults)
        padDefaultsBtn.bezelStyle = .rounded; padDefaultsBtn.controlSize = .small
        padDefaultsBtn.toolTip = L("Bağlı Xbox kolunun atamalarını varsayılana sıfırlar (Profil 1).", "Resets the connected Xbox controller's mappings to defaults (Profile 1).")

        var views: [NSView] = [Layout.row([title, exitBtn]), perm,
                               Layout.row([assignBtn, comboBtn, comboClear], spacing: 6), last,
                               daemonChk,
                               Layout.row([devLbl, popup, padDefaultsBtn], spacing: 6)]
        views.append(contentsOf: [moveSpeed, scrollSpeed, swipeV, swipeH].map { $0.view as NSView })
        let header = NSStackView(views: views)
        header.orientation = .vertical; header.alignment = .leading; header.spacing = 8
        header.edgeInsets = NSEdgeInsets(top: 12, left: 15, bottom: 0, right: 15)
        header.translatesAutoresizingMaskIntoConstraints = false

        list.orientation = .vertical; list.alignment = .leading; list.spacing = 6
        list.translatesAutoresizingMaskIntoConstraints = false
        let doc = FlippedView()
        doc.translatesAutoresizingMaskIntoConstraints = false
        doc.addSubview(list)
        let scroll = NSScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        scroll.hasVerticalScroller = true; scroll.hasHorizontalScroller = false
        scroll.autohidesScrollers = true; scroll.drawsBackground = false; scroll.borderType = .noBorder
        scroll.documentView = doc

        let content = NSView()
        content.addSubview(header); content.addSubview(scroll)
        let clip = scroll.contentView
        NSLayoutConstraint.activate([
            header.topAnchor.constraint(equalTo: content.topAnchor),
            header.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            header.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            scroll.topAnchor.constraint(equalTo: header.bottomAnchor, constant: 8),
            scroll.leadingAnchor.constraint(equalTo: content.leadingAnchor),
            scroll.trailingAnchor.constraint(equalTo: content.trailingAnchor),
            scroll.bottomAnchor.constraint(equalTo: content.bottomAnchor),
            doc.topAnchor.constraint(equalTo: clip.topAnchor),
            doc.leadingAnchor.constraint(equalTo: clip.leadingAnchor),
            doc.trailingAnchor.constraint(equalTo: clip.trailingAnchor),
            list.topAnchor.constraint(equalTo: doc.topAnchor, constant: 4),
            list.leadingAnchor.constraint(equalTo: doc.leadingAnchor, constant: 15),
            list.trailingAnchor.constraint(lessThanOrEqualTo: doc.trailingAnchor),
            list.bottomAnchor.constraint(equalTo: doc.bottomAnchor, constant: -12)
        ])

        win = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 350, height: 700),
                       styleMask: [.titled, .closable], backing: .buffered, defer: false)
        win.title = "Mac Remote"
        win.isReleasedWhenClosed = false
        win.delegate = self
        win.contentView = content
        win.setContentSize(NSSize(width: 350, height: 700))
        win.center()
    }

    func applicationDidFinishLaunching(_ n: Notification) {
        let opts = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(opts)
        if !CGPreflightListenEventAccess() { _ = CGRequestListenEventAccess() }

        refreshDisplays()
        NotificationCenter.default.addObserver(forName: NSApplication.didChangeScreenParametersNotification,
                                               object: nil, queue: .main) { _ in refreshDisplays() }
        buildUI()

        // Kayıtlı atamaları yükle (yalnızca mevcut profillere ait olanlar)
        if let d = UserDefaults.standard.data(forKey: "maps2"),
           let saved = try? JSONDecoder().decode([Mapping].self, from: d) {
            for m in saved where m.mouse != "macro" && (m.layer ?? 0) < profileCount {
                addRow(Row(device: m.device, page: m.page, usage: m.usage,
                           k1: m.mouse == nil ? m.k1 : nil, k2: m.k2, k3: m.k3,
                           mouse: m.mouse, appPath: m.app, layer: m.layer ?? 0, gesture: m.gesture), filter: false)
            }
        }
        rebuildTable()

        // Klavyeden tuş yakalama (kutular için)
        NSEvent.addLocalMonitorForEvents(matching: [.keyDown, .flagsChanged, .systemDefined]) { ev in
            guard let box = activeBox else { return ev }
            if ev.type == .systemDefined {                       // ses / parlaklık / oynat vb. medya tuşları
                guard ev.subtype.rawValue == 8 else { return ev }
                let nx = (ev.data1 & 0xFFFF0000) >> 16
                let isDown = ((ev.data1 & 0xFF00) >> 8) == 0xA
                guard isDown else { return nil }
                activeBox = nil
                box.set(1000 + nx)
                return nil
            }
            var code = Int(ev.keyCode)
            if let m = keyToMedia[code] { code = m }
            if ev.type == .flagsChanged {
                guard let f = modNSFlag[code], ev.modifierFlags.contains(f) else { return nil }
            }
            activeBox = nil
            box.set(code)
            return nil
        }

        onHID = { [weak self] dev, page, usage, down in self?.handle(dev, page, usage, down) }
        onDevice = { [weak self] name in self?.addDevice(name) }
        applyFilter()
        setupStatusItem()

        hidErr = startHID()
        UserDefaults.standard.removeObject(forKey: "layerKey")
        writeGUIPid()
        NotificationCenter.default.addObserver(forName: NSApplication.willTerminateNotification, object: nil, queue: nil) { _ in removeGUIPid() }
        if daemonEnabled { installDaemon() }       // uygulama yeri değiştiyse dinleyiciyi güncelle
        updateComboUI()
        refreshPerm()
        // İkon modu: kayıtlı atama varsa pencere gizli başlar; ilk kurulumda ayar için açılır
        if rows.isEmpty { showWindow() }
        // İzin durumu yalnızca pencere görünürken yoklanır
        Timer.scheduledTimer(withTimeInterval: 3, repeats: true) { [weak self] _ in
            if self?.win.isVisible == true { self?.refreshPerm() }
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { false }

    func applicationShouldHandleReopen(_ app: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        showWindow(); return true
    }

    // Başka bir pencereye/uygulamaya tıklanınca bu pencere kaybolur; ikona tıklayınca tekrar açılır
    func windowDidResignKey(_ n: Notification) {
        if !busy && win.isVisible { hideWindow() }
    }

    func hideWindow() {
        activeBox?.refresh(); activeBox = nil
        win.orderOut(nil)
        lastHide = Date()
    }

    @objc func toggleWindow() {
        if win.isVisible { hideWindow() }
        else if Date().timeIntervalSince(lastHide) > 0.3 { showWindow() }   // ikona tıklamayla az önce gizlendiyse tekrar açma
    }

    @objc func showWindow() {
        refreshPerm()
        if let f = statusItem?.button?.window?.frame, f.width > 0 {
            let vis = (statusItem.button?.window?.screen ?? NSScreen.main)?.visibleFrame ?? .zero
            let x = min(max(f.midX - win.frame.width / 2, vis.minX + 8), max(vis.minX + 8, vis.maxX - win.frame.width - 8))
            win.setFrameTopLeftPoint(NSPoint(x: x, y: f.minY - 4))
        }
        NSApp.activate(ignoringOtherApps: true)
        win.makeKeyAndOrderFront(nil)
    }

    // ---- Satır olayları ----
    func rowFor(_ c: NSControl) -> Row? {
        guard let id = c.identifier?.rawValue else { return nil }
        return rows.first { $0.key == id }
    }

    // "⋯" menüsünden seçilen eylem (fare / kaydırma / hareket / uygulama / klavye tuşu)
    @objc func moreChosen(_ it: NSMenuItem) {
        guard let id = it.representedObject as? String, let row = rows.first(where: { $0.key == id }) else { return }
        let m = mouseOptions[it.tag].0
        let old = row.mouse
        row.mouse = m.isEmpty ? nil : m
        if m == "app" && row.appPath == nil, !chooseApp(for: row) { row.mouse = old }
        if m == "gesture", let c = row.gesture?.first?.count, c != 3 { row.gesture = nil }
        if m == "gesture" && row.gesture == nil, !drawGesture(for: row) { row.mouse = old }
        row.updateVisibility()
        commit()
    }

    // Diyalog açıkken ana pencere odağı kaybetse bile gizlenmez
    func modal<T>(_ body: () -> T) -> T {
        busy = true
        NSApp.activate(ignoringOtherApps: true)
        defer { busy = false; win.makeKeyAndOrderFront(nil) }
        return body()
    }

    @discardableResult
    func chooseApp(for row: Row) -> Bool {
        let panel = NSOpenPanel()
        panel.title = L("Açılacak uygulamayı seç", "Choose the app to open")
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [UTType.application]
        panel.canChooseFiles = true; panel.canChooseDirectories = false; panel.allowsMultipleSelection = false
        guard modal({ panel.runModal() }) == .OK, let url = panel.url else { return false }
        row.appPath = url.path
        return true
    }

    @discardableResult
    func drawGesture(for row: Row) -> Bool {
        let pad = GesturePad(frame: NSRect(x: 0, y: 0, width: 300, height: 240))
        if let g = row.gesture { pad.load(g) }
        let a = NSAlert()
        a.messageText = L("Hareketi çiz", "Draw the gesture")
        a.informativeText = L("Kutuda fareyi basılı tutup sürükleyerek hareketi çiz. Yeşil nokta başlangıç, kırmızı nokta bitiş. Tuşa basınca hareket, imlecin o anki yerinden başlayarak oynatılır.",
                              "Hold the mouse button and drag in the box to draw. Green dot = start, red dot = end. When you press the key, the gesture is replayed starting at the current cursor position.")
        a.accessoryView = pad
        a.addButton(withTitle: L("Kaydet", "Save")); a.addButton(withTitle: L("İptal", "Cancel"))
        guard modal({ a.runModal() }) == .alertFirstButtonReturn, !pad.points.isEmpty else { return false }
        row.gesture = pad.points
        return true
    }

    @objc func gestureBtnTapped(_ b: NSButton) {
        if let row = rowFor(b), drawGesture(for: row) { commit() }
    }

    @objc func appBtnTapped(_ b: NSButton) {
        if let row = rowFor(b), chooseApp(for: row) { commit() }
    }

    // ---- Durum / profil ----
    func updateStatusTitle() {
        statusItem?.button?.title = assigning ? " ●" : ""     // profil numarası artık gösterilmez
    }

    func setProfile(_ n: Int, sound: Bool = true) {
        profile = n % profileCount
        profLbl.stringValue = L("Aktif profil: Profil ", "Active profile: Profile ") + "\(profile + 1)"
        if sound { NSSound(named: "Pop")?.play() }
    }

    func updateLayerUI() {
        if pickingLayer { layerBtn.title = L("Kumandada tuşa bas…", "Press a remote key…"); return }
        if let k = layerKey {
            let parts = k.split(separator: "|").map(String.init)
            if parts.count >= 3, let pg = Int(parts[1]), let us = Int(parts[2]) {
                layerBtn.title = L("Profil tuşu: ", "Profile key: ") + sourceName(pg, us)
                layerBtn.toolTip = "\(parts[0]) · \(sourceName(pg, us))"
                return
            }
        }
        layerBtn.title = L("Profil tuşu: Seç…", "Profile key: Choose…")
        layerBtn.toolTip = L("Profil tuşu olacak kumanda tuşuna bas", "Press the remote key to use as the profile key")
    }

    func updateComboUI() {
        if recordingCombo {
            comboBtn.title = L("Tuşlara birlikte bas…", "Hold keys together…"); return
        }
        if comboKeys.isEmpty {
            comboBtn.title = L("Aç/kapat: Seç…", "Open/quit: Choose…")
            comboBtn.toolTip = L("Gamepad'de birlikte basılacak tuşları seç", "Choose the gamepad keys to press together")
            return
        }
        let parts: [String] = comboKeys.sorted().map { k in
            let p = k.split(separator: "|").map(String.init)
            if p.count >= 3, let pg = Int(p[p.count - 2]), let us = Int(p[p.count - 1]) { return codeLabel(pg, us) }
            return k
        }
        comboBtn.title = L("Aç/kapat: ", "Open/quit: ") + parts.joined(separator: " + ")
        comboBtn.toolTip = L("Değiştirmek için tıkla", "Click to change")
    }

    @objc func pickComboTapped() {
        recordingCombo = true; comboAcc = []; comboDown = []; updateComboUI()
    }

    @objc func clearCombo() {
        recordingCombo = false; comboKeys = []; comboHeld = []
        UserDefaults.standard.removeObject(forKey: "toggleCombo")
        updateComboUI()
    }

    @objc func daemonToggled() {
        let on = daemonChk.state == .on
        UserDefaults.standard.set(on, forKey: "daemonEnabled")
        if on { installDaemon(force: true) } else { uninstallDaemon() }
    }

    @objc func pickLayerTapped() { pickingLayer = true; updateLayerUI() }

    @objc func clearLayer() {
        layerKey = nil; pickingLayer = false
        UserDefaults.standard.removeObject(forKey: "layerKey")
        setProfile(0, sound: false)
        updateLayerUI()
    }

    @objc func segChanged() { editLayer = seg.selectedSegment; applyFilter() }

    func refreshPerm() {
        let ax = AXIsProcessTrusted(), im = CGPreflightListenEventAccess()
        perm.stringValue = L("Erişilebilirlik: ", "Accessibility: ") + (ax ? "✅" : "❌") + L("   Giriş İzleme: ", "   Input Monitoring: ") + (im ? "✅" : "❌")
            + (hidErr == kIOReturnSuccess ? "" : L("   ⚠️ HID açılamadı (", "   ⚠️ HID failed to open (") + "\(hidErr))")
        perm.isHidden = ax && im && hidErr == kIOReturnSuccess   // her şey tamamsa satırı gizle
    }

    @objc func toggleAssign() {
        assigning.toggle()
        Hold.stop(); setProfile(0, sound: false); pickingLayer = false; updateLayerUI()
        activeBox?.refresh(); activeBox = nil
        if !assigning { clearEmpty(); commit() }
        assignBtn.title = assigning ? L("⏹ Atamayı bitir", "⏹ Stop assigning") : L("▶︎ Atamayı başlat", "▶︎ Start assigning")
        last.stringValue = assigning ? L("Atama açık: kumandada bir tuşa bas.", "Assigning is on: press a key on the remote.")
                                     : L("Atama kapalı. Yalnızca atanmış tuşlar çalışır.", "Assigning is off. Only assigned keys work.")
        updateStatusTitle()
    }

    // Menü çubuğu ikonu (bir kez çizilir)
    func menuIcon() -> NSImage {
        let img = NSImage(size: NSSize(width: 18, height: 18), flipped: false) { _ in
            NSColor.black.setStroke(); NSColor.black.setFill()
            let body = NSBezierPath(roundedRect: NSRect(x: 5.5, y: 1.5, width: 7, height: 15), xRadius: 3.2, yRadius: 3.2)
            body.lineWidth = 1.3; body.stroke()
            NSBezierPath(ovalIn: NSRect(x: 7.4, y: 10.6, width: 3.2, height: 3.2)).fill()
            NSBezierPath(ovalIn: NSRect(x: 8.0, y: 6.6, width: 2.0, height: 2.0)).fill()
            NSBezierPath(ovalIn: NSRect(x: 8.0, y: 3.6, width: 2.0, height: 2.0)).fill()
            return true
        }
        img.isTemplate = true
        return img
    }

    // İkona tıklamak menü değil, doğrudan pencereyi açar/kapatır
    func setupStatusItem() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        guard let b = statusItem.button else { return }
        b.image = menuIcon()
        b.imagePosition = .imageLeft
        b.toolTip = "Mac Remote"
        b.target = self; b.action = #selector(toggleWindow)
    }

    func execute(_ m: Mapping, _ base: String, _ down: Bool) {
        if let mo = m.mouse {
            switch mo {
            case "app": if down, let path = m.app { openApp(path) }
            case "menubar": if down { toggleMenuBarAutoHide() }
            case "left", "right", "middle", "double", "triple", "back", "forward", "button6", "button7": if down { mouseClick(mo) }
            case "leftHold", "rightHold", "middleHold": mouseHold(mo, down: down)
            case "videoNext": if down { swipe(.down) }
            case "videoPrev": if down { swipe(.up) }
            case "swipeRight": if down { swipe(.right) }
            case "swipeLeft": if down { swipe(.left) }
            case "gesture": if down, let g = m.gesture { playGesture(g) }
            default: if down { Hold.press(base, mo) } else { Hold.release(base) }
            }
            return
        }
        if down { performMapping(m) }
    }

    func handle(_ dev: String, _ page: Int, _ usage: Int, _ down: Bool) {
        let base = "\(dev)|\(page)|\(usage)"

        // Aç/kapat kombinasyonunu kaydet: tuşlara birlikte bas, hepsini bırakınca kaydedilir
        if recordingCombo {
            if down { comboAcc.insert(base); comboDown.insert(base) } else { comboDown.remove(base) }
            if !comboAcc.isEmpty && comboDown.isEmpty {
                comboKeys = comboAcc; comboHeld = []; recordingCombo = false
                UserDefaults.standard.set(Array(comboAcc), forKey: "toggleCombo")
                updateComboUI()
            }
            return
        }
        // Arka plan dinleyicisi kapalıysa kombinasyon uygulamayı yalnızca kapatır (dinleyici açıksa o halleder)
        if !daemonEnabled && !assigning && !pickingLayer { comboFeed(base, down) { NSApp.terminate(nil) } }

        if let s = selected, dev != s { return }

        // Profil tuşunu seçme
        if pickingLayer {
            guard down else { return }
            layerKey = base; pickingLayer = false
            UserDefaults.standard.set(base, forKey: "layerKey")
            updateLayerUI()
            return
        }

        // Atama modu: yeni tuşlar için satır oluştur, atamaları çalıştırma
        if assigning {
            if let h = heldMouse { mouseHold(h, down: false) }    // takılı kalmasın
            guard down else { return }
            let key = base + "|\(editLayer)"
            last.stringValue = L("Son sinyal: ", "Last signal: ") + "\(dev) · \(sourceName(page, usage))"
            if let row = rows.first(where: { $0.key == key }) { row.flash() }
            else { addRow(Row(device: dev, page: page, usage: usage, k1: nil, k2: nil, layer: editLayer)) }
            return
        }

        // Profil tuşu: her basışta sıradaki profile geçer (Profil 1 → 2 → 3 → 1)
        if base == layerKey {
            guard down else { return }
            let now = Date()
            if now.timeIntervalSince(lastProfileSwitch) < 0.25 { return } // tekrar eden sinyalleri yok say
            lastProfileSwitch = now
            setProfile(profile + 1)
            return
        }

        if !down {
            Hold.release(base)
            if let mo = table[base + "|\(profile)"]?.mouse, mo.hasSuffix("Hold") { mouseHold(mo, down: false) }
            return
        }
        guard let m = table[base + "|\(profile)"] else { return }
        execute(m, base, true)
    }

    func addRow(_ row: Row, filter: Bool = true) {
        for b in [row.b1, row.b2, row.b3] { b.onChange = { [weak self] _ in self?.commit() } }
        let id = NSUserInterfaceItemIdentifier(row.key)
        for it in (row.more.menu?.items ?? []).dropFirst() {
            it.target = self; it.action = #selector(moreChosen(_:)); it.representedObject = row.key
        }
        row.appBtn.target = self; row.appBtn.action = #selector(appBtnTapped(_:))
        row.gestureBtn.target = self; row.gestureBtn.action = #selector(gestureBtnTapped(_:))
        row.del.target = self; row.del.action = #selector(deleteTapped(_:))
        for c in [row.appBtn, row.gestureBtn, row.del] { c.identifier = id }
        rows.append(row)
        list.addArrangedSubview(row.view)
        if filter { applyFilter() }
    }

    @objc func deleteTapped(_ b: NSButton) {
        guard let r = rowFor(b), let i = rows.firstIndex(where: { $0 === r }) else { return }
        rows.remove(at: i)
        list.removeArrangedSubview(r.view); r.view.removeFromSuperview()
        commit()
    }

    func rebuildTable() {
        table = [:]
        for r in rows {
            if let mo = r.mouse {
                if mo == "app" && r.appPath == nil { continue }
                if mo == "gesture" && r.gesture == nil { continue }
                table[r.key] = Mapping(device: r.device, page: r.page, usage: r.usage, k1: -1, k2: nil,
                                       mouse: mo, app: r.appPath, layer: r.layer, gesture: r.gesture)
                continue
            }
            let ks = [r.b1.code, r.b2.code, r.b3.code].compactMap { $0 }   // boş kutular atlanır
            if let k1 = ks.first {
                table[r.key] = Mapping(device: r.device, page: r.page, usage: r.usage, k1: k1,
                                       k2: ks.count > 1 ? ks[1] : nil, layer: r.layer, k3: ks.count > 2 ? ks[2] : nil)
            }
        }
    }

    func commit() {
        rebuildTable()
        UserDefaults.standard.set(try? JSONEncoder().encode(Array(table.values)), forKey: "maps2")
    }
}

if CommandLine.arguments.contains("--daemon") {
    runDaemon()                       // arka plan dinleyicisi: arayüz yok
} else {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)   // Dock'ta görünmez, yalnızca menü çubuğu ikonu
    app.run()
}
