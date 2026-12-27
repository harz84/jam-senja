import SwiftUI
import AppKit
import Combine

// ===== Jendela desktop, jendela pengaturan, dan ikon menu bar =====
final class Delegasi: NSObject, NSApplicationDelegate {
    var jendela: NSWindow!
    var jendelaSetelan: NSWindow?
    var ikon: NSStatusItem!
    var langganan: AnyCancellable?
    var langgananKuota: AnyCancellable?
    let notch = PengelolaNotch()

    func applicationDidFinishLaunching(_ n: Notification) {
        let isi = NSHostingView(rootView: Tampilan())
        let ukuran = isi.fittingSize
        jendela = NSWindow(contentRect: NSRect(origin: .zero, size: ukuran),
                           styleMask: .borderless, backing: .buffered, defer: false)
        jendela.contentView = isi
        jendela.isOpaque = false
        jendela.backgroundColor = .clear
        jendela.level = NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
        jendela.collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        jendela.isMovableByWindowBackground = true
        if let layar = NSScreen.main?.visibleFrame {
            jendela.setFrameOrigin(NSPoint(x: layar.maxX - ukuran.width - 30, y: layar.maxY - ukuran.height - 30))
        }
        jendela.setFrameAutosaveName("JamSenja2")
        langganan = Setelan.bersama.$data.sink { [weak self] data in
            if data.tampilkanJam { self?.jendela.orderFront(nil) } else { self?.jendela.orderOut(nil) }
        }
        notch.mulai()
        if Setelan.bersama.data.lokasiOtomatis == true { Lokasi.bersama.deteksi() }

        ikon = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        // sisa kuota Claude sesi 5 jam; kembali ke 🌅 jika data belum ada
        langgananKuota = notch.kuota.$sesi.sink { [weak self] sesi in
            if let s = sesi {
                self?.ikon.button?.title = ""
                self?.ikon.button?.image = labelOranye("5j \(Int(s.sisa.rounded()))%")
            } else {
                self?.ikon.button?.image = nil
                self?.ikon.button?.title = "🌅"
            }
        }
        let menu = NSMenu()
        let atur = NSMenuItem(title: "Pengaturan…", action: #selector(bukaSetelan), keyEquivalent: ",")
        atur.target = self
        menu.addItem(atur)
        menu.addItem(.separator())
        menu.addItem(withTitle: "Keluar Jam Senja", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        ikon.menu = menu
        pasangMenuEdit()
    }

    // agar salin dan tempel berfungsi di jendela pengaturan
    func pasangMenuEdit() {
        let utama = NSMenu()
        let wadah = NSMenuItem()
        let edit = NSMenu(title: "Edit")
        edit.addItem(withTitle: "Potong", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        edit.addItem(withTitle: "Salin", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        edit.addItem(withTitle: "Tempel", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        edit.addItem(withTitle: "Pilih Semua", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        wadah.submenu = edit
        utama.addItem(wadah)
        NSApp.mainMenu = utama
    }

    @objc func bukaSetelan() {
        if jendelaSetelan?.isVisible != true {
            let isi = NSHostingView(rootView: Pengaturan())
            let w = NSWindow(contentRect: NSRect(origin: .zero, size: isi.fittingSize),
                             styleMask: [.titled, .closable], backing: .buffered, defer: false)
            w.title = "Pengaturan Jam Senja"
            w.contentView = isi
            w.isReleasedWhenClosed = false
            w.center()
            jendelaSetelan = w
        }
        NSApp.activate(ignoringOtherApps: true)
        jendelaSetelan?.makeKeyAndOrderFront(nil)
    }
}

// kotak oranye berisi teks putih untuk menu bar
func labelOranye(_ teks: String) -> NSImage {
    let atribut: [NSAttributedString.Key: Any] = [
        .font: NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .bold),
        .foregroundColor: NSColor.white
    ]
    let ukuranTeks = (teks as NSString).size(withAttributes: atribut)
    let ukuran = NSSize(width: ceil(ukuranTeks.width) + 12, height: 18)
    let gambar = NSImage(size: ukuran, flipped: false) { kotak in
        NSColor(srgbRed: 0.88, green: 0.42, blue: 0.10, alpha: 1).setFill()
        NSBezierPath(roundedRect: kotak, xRadius: 5, yRadius: 5).fill()
        let letak = NSPoint(x: 6, y: (kotak.height - ukuranTeks.height) / 2)
        (teks as NSString).draw(at: letak, withAttributes: atribut)
        return true
    }
    gambar.isTemplate = false   // agar warnanya tidak diubah oleh macOS
    return gambar
}

let app = NSApplication.shared
let delegasi = Delegasi()
app.delegate = delegasi
app.setActivationPolicy(.accessory)
app.run()
