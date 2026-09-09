// Network interface traversal adapted from jodacame/NetSpeed (MIT).
import Cocoa
import ServiceManagement
struct Counter { let down: UInt64; let up: UInt64 }
func currentNetworkBytes() -> [String: Counter]? {
    var head: UnsafeMutablePointer<ifaddrs>?
    guard getifaddrs(&head) == 0, let first = head else { return nil }
    defer { freeifaddrs(head) }
    var result: [String: Counter] = [:]
    var cursor: UnsafeMutablePointer<ifaddrs>? = first
    while let interface = cursor?.pointee {
        defer { cursor = interface.ifa_next }
        let name = String(cString: interface.ifa_name)
        guard let address = interface.ifa_addr, address.pointee.sa_family == UInt8(AF_LINK),
              interface.ifa_flags & UInt32(IFF_UP) != 0,
              name.hasPrefix("en") || name.hasPrefix("utun") || name.hasPrefix("ppp"),
              let data = interface.ifa_data else { continue }
        let value = data.assumingMemoryBound(to: if_data.self).pointee
        result[name] = Counter(down: UInt64(value.ifi_ibytes), up: UInt64(value.ifi_obytes))
    }
    return result
}
func rate(_ bytes: Double, bits: Bool) -> String {
    var value = max(0, bytes) * (bits ? 8 : 1)
    let units = bits ? ["bps", "Kbps", "Mbps", "Gbps", "Tbps"] : ["B/s", "KB/s", "MB/s", "GB/s", "TB/s"]
    var index = 0
    while value >= 1000 && index < units.count - 1 { value /= 1000; index += 1 }
    return String(format: value < 10 && index > 0 ? "%.1f %@" : "%.0f %@", value, units[index])
}
func delta(_ now: UInt64, _ before: UInt64) -> Double { now >= before ? Double(now - before) : 0 }
func speeds(_ now: [String: Counter], _ before: [String: Counter], elapsed: Double, selected: String) -> (Double, Double) {
    guard elapsed > 0 && elapsed < 15 else { return (0, 0) }
    var down = 0.0, up = 0.0
    for (name, count) in now where selected == "auto" ? name.hasPrefix("en") : name == selected {
        guard let old = before[name] else { continue }
        down += delta(count.down, old.down); up += delta(count.up, old.up)
    }
    return (down / elapsed, up / elapsed)
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    let defaults = UserDefaults.standard
    var status: NSStatusItem!
    var timer: Timer?
    var previous: [String: Counter] = [:]
    var timestamp = ProcessInfo.processInfo.systemUptime
    var down = 0.0, up = 0.0
    var totalDown = 0.0, totalUp = 0.0
    var valid = true
    var bits: Bool { defaults.bool(forKey: "bits") }
    var selected: String { defaults.string(forKey: "interface") ?? "auto" }
    var interval: Double { defaults.double(forKey: "interval") == 0 ? 1 : defaults.double(forKey: "interval") }
    var compact: Bool { !defaults.bool(forKey: "singleLine") }
    var fontName: String { defaults.string(forKey: "font") ?? "" }
    var menuFont: NSFont {
        if !fontName.isEmpty, let font = NSFont(name: fontName, size: 13) { return font }
        return .systemFont(ofSize: 13)
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        guard NSRunningApplication.runningApplications(withBundleIdentifier: Bundle.main.bundleIdentifier ?? "studio.jiayu.netspeed").count <= 1 else { NSApp.terminate(nil); return }
        status = NSStatusBar.system.statusItem(withLength: 96)
        status.button?.setAccessibilityLabel("JIAYU 网速")
        previous = currentNetworkBytes() ?? [:]
        let menu = NSMenu(); menu.delegate = self; status.menu = menu
        restartTimer(); render()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(wake), name: NSWorkspace.didWakeNotification, object: nil)
    }
    @objc func wake() { previous = currentNetworkBytes() ?? [:]; timestamp = ProcessInfo.processInfo.systemUptime; down = 0; up = 0; render() }
    func restartTimer() {
        timer?.invalidate()
        let newTimer = Timer(timeInterval: interval, repeats: true) { [weak self] _ in self?.tick() }
        newTimer.tolerance = interval * 0.15
        RunLoop.main.add(newTimer, forMode: .common); timer = newTimer
    }
    func tick() {
        let now = ProcessInfo.processInfo.systemUptime
        let elapsed = now - timestamp; timestamp = now
        guard let snapshot = currentNetworkBytes() else { valid = false; previous = [:]; down = 0; up = 0; render(); return }
        valid = selected == "auto" ? snapshot.keys.contains(where: { $0.hasPrefix("en") }) : snapshot[selected] != nil
        (down, up) = speeds(snapshot, previous, elapsed: elapsed, selected: selected)
        totalDown += down * elapsed; totalUp += up * elapsed
        previous = snapshot; render()
    }
    func render() {
        guard let button = status.button else { return }
        let d = valid ? rate(down, bits: bits) : "—", u = valid ? rate(up, bits: bits) : "—"
        // Draw inside a centered image instead of a multiline button title:
        // AppKit aligns multiline titles to a single baseline on tall menu bars.
        let width: CGFloat = compact ? 62 : 142
        let height: CGFloat = 20
        let stacked = compact
        let drawing = NSImage(size: NSSize(width: width, height: height), flipped: false) { rect in
            let attributes: [NSAttributedString.Key: Any] = [
                .font: NSFont.monospacedDigitSystemFont(ofSize: stacked ? 9 : 10, weight: .medium),
                .foregroundColor: NSColor.black
            ]
            func draw(_ text: String, centerY: CGFloat, right: Bool) {
                let string = text as NSString
                let size = string.size(withAttributes: attributes)
                let x = right ? rect.width - size.width : (rect.width - size.width) / 2
                string.draw(at: NSPoint(x: max(0, x), y: centerY - size.height / 2), withAttributes: attributes)
            }
            if stacked {
                draw("↑ \(u)", centerY: 15, right: true)
                draw("↓ \(d)", centerY: 5, right: true)
            } else {
                draw("↑ \(u)  ↓ \(d)", centerY: 10, right: false)
            }
            return true
        }
        drawing.isTemplate = true
        button.title = ""
        button.image = drawing
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleNone
        status.length = width + 8
        button.toolTip = "JIAYU 网速 · 上传 \(u) · 下载 \(d)\n点击切换单位、布局和网络接口"
        button.setAccessibilityValue("上传 \(u)，下载 \(d)")
    }
    func item(_ menu: NSMenu, _ title: String, _ selector: Selector? = nil, value: Any? = nil, checked: Bool = false) {
        let row = NSMenuItem(title: title, action: selector, keyEquivalent: "")
        row.target = self; row.representedObject = value; row.state = checked ? .on : .off
        menu.addItem(row)
    }
    func submenu(_ parent: NSMenu, _ title: String) -> NSMenu {
        let row = NSMenuItem(title: title, action: nil, keyEquivalent: "")
        let child = NSMenu(title: title); child.font = menuFont; row.submenu = child; parent.addItem(row); return child
    }
    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems(); menu.font = menuFont
        item(menu, "JIAYU 网速")
        item(menu, valid ? "↑ \(rate(up, bits: bits))    ↓ \(rate(down, bits: bits))" : "当前接口未连接")
        item(menu, "本次累计 ↑ \(rate(totalUp, bits: false).replacingOccurrences(of: "/s", with: ""))  ↓ \(rate(totalDown, bits: false).replacingOccurrences(of: "/s", with: ""))")
        menu.addItem(.separator())
        item(menu, "速度模式 · KB/s、MB/s", #selector(unit(_:)), value: false, checked: !bits)
        item(menu, "速率模式 · Kbps、Mbps", #selector(unit(_:)), value: true, checked: bits)
        let layout = submenu(menu, "菜单栏布局")
        item(layout, "紧凑双行", #selector(layout(_:)), value: false, checked: compact)
        item(layout, "水平单行", #selector(layout(_:)), value: true, checked: !compact)
        let refresh = submenu(menu, "刷新间隔")
        for seconds in [0.5, 1.0, 2.0, 3.0] { item(refresh, "\(seconds) 秒", #selector(refresh(_:)), value: seconds, checked: interval == seconds) }
        let interfaces = submenu(menu, "网络接口")
        item(interfaces, "自动 · 物理网卡合计", #selector(network(_:)), value: "auto", checked: selected == "auto")
        let names = Set(previous.keys).union(selected == "auto" ? [] : [selected]).sorted()
        for name in names { item(interfaces, name + (previous[name] == nil ? " · 未连接" : ""), #selector(network(_:)), value: name, checked: name == selected) }
        item(interfaces, "自动模式排除 VPN 隧道，避免重复计数")
        let fonts = submenu(menu, "菜单字体")
        item(fonts, "默认 · 系统字体", #selector(font(_:)), value: "", checked: fontName.isEmpty)
        for family in NSFontManager.shared.availableFontFamilies.sorted() {
            item(fonts, family, #selector(font(_:)), value: family, checked: fontName == family)
        }
        menu.addItem(.separator())
        if #available(macOS 13.0, *) {
            item(menu, "登录时启动", #selector(login), checked: SMAppService.mainApp.status == .enabled)
            if SMAppService.mainApp.status == .requiresApproval { item(menu, "在系统设置中允许启动…", #selector(loginSettings)) }
        }
        item(menu, "关于 JIAYU 网速", #selector(about))
        item(menu, "退出", #selector(quit))
    }
    @objc func unit(_ sender: NSMenuItem) { defaults.set(sender.representedObject as? Bool ?? false, forKey: "bits"); render() }
    @objc func layout(_ sender: NSMenuItem) { defaults.set(sender.representedObject as? Bool ?? false, forKey: "singleLine"); render() }
    @objc func refresh(_ sender: NSMenuItem) { defaults.set(sender.representedObject as? Double ?? 1, forKey: "interval"); restartTimer() }
    @objc func font(_ sender: NSMenuItem) { defaults.set(sender.representedObject as? String ?? "", forKey: "font") }
    @objc func network(_ sender: NSMenuItem) { defaults.set(sender.representedObject as? String ?? "auto", forKey: "interface"); totalDown = 0; totalUp = 0; wake() }
    @objc func login() {
        if #available(macOS 13.0, *) {
            do { if SMAppService.mainApp.status == .enabled { try SMAppService.mainApp.unregister() } else { try SMAppService.mainApp.register() } }
            catch { let alert = NSAlert(); alert.messageText = "无法修改登录启动设置"; alert.informativeText = error.localizedDescription; alert.runModal() }
        }
    }
    @objc func loginSettings() { if #available(macOS 13.0, *) { SMAppService.openSystemSettingsLoginItems() } }
    @objc func about() {
        let alert = NSAlert(); alert.messageText = "JIAYU 网速 1.0.2"
        alert.informativeText = "轻量原生菜单栏网速工具\n\n1 MB/s = 8 Mbps；单位采用十进制。\n显示实际网络流量，不是宽带套餐或链路协商速率。\n自动统计物理网卡，包括局域网流量；可单独选择 VPN 接口。\n累计流量在重启或切换接口后重新统计。\n\n网络读取代码改编自 jodacame/NetSpeed（MIT）。\n无遥测、无第三方运行依赖。"
        alert.runModal()
    }
    @objc func quit() { NSApp.terminate(nil) }
}

if CommandLine.arguments.contains("--self-test") {
    func check(_ condition: @autoclosure () -> Bool, _ name: String) { if !condition() { fatalError(name) }; print("PASS \(name)") }
    check(rate(1_000_000, bits: true) == "8.0 Mbps", "byte-to-bit conversion")
    check(rate(1_000_000, bits: false) == "1.0 MB/s", "decimal byte units")
    let old = ["en0": Counter(down: 100, up: 100), "utun0": Counter(down: 100, up: 100)]
    let new = ["en0": Counter(down: 2100, up: 1100), "utun0": Counter(down: 2100, up: 1100), "en9": Counter(down: 999999, up: 999999)]
    let a = speeds(new, old, elapsed: 2, selected: "auto")
    check(a.0 == 1000 && a.1 == 500, "elapsed time; VPN exclusion; new interface baseline")
    check(speeds(new, old, elapsed: 2, selected: "utun0").0 == 1000, "explicit VPN selection")
    check(speeds(old, new, elapsed: 1, selected: "auto").0 == 0, "counter reset")
    check(speeds(new, old, elapsed: 100, selected: "auto").0 == 0, "sleep gap")
    check(currentNetworkBytes() != nil, "live interface counters")
} else if CommandLine.arguments.contains("--sample") {
    var old = currentNetworkBytes() ?? [:]; var time = ProcessInfo.processInfo.systemUptime
    for _ in 0..<5 { Thread.sleep(forTimeInterval: 1); let now = currentNetworkBytes() ?? [:]; let t = ProcessInfo.processInfo.systemUptime; let s = speeds(now, old, elapsed: t-time, selected: "auto"); print("down=\(rate(s.0, bits: false)) up=\(rate(s.1, bits: false)) interfaces=\(now.keys.sorted())"); old = now; time = t }
} else {
    let app = NSApplication.shared
    app.setActivationPolicy(.accessory)
    let delegate = AppDelegate(); app.delegate = delegate; app.run()
}
