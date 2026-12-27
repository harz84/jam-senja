import SwiftUI
import AppKit

// ===== Kuota Claude, dibaca lewat alat baris perintah CodexBar =====
struct Jendela { let sisa: Double; let reset: Date? }

final class Kuota: ObservableObject {
    @Published var sesi: Jendela?
    @Published var mingguan: Jendela?
    @Published var pesan = "Memuat kuota Claude…"
    @Published var diperbarui: Date?
    private var sedangJalan = false
    private var terakhirCoba = Date.distantPast

    func muat(minimalJeda: TimeInterval) {
        guard !sedangJalan, Date().timeIntervalSince(terakhirCoba) >= minimalJeda else { return }
        sedangJalan = true
        terakhirCoba = Date()
        DispatchQueue.global(qos: .utility).async {
            let data = Kuota.jalankan()
            DispatchQueue.main.async { self.olah(data); self.sedangJalan = false }
        }
    }

    private static func jalankan() -> Data? {
        let lokasi = ["/opt/homebrew/bin/codexbar", "/usr/local/bin/codexbar"]
        guard let cli = lokasi.first(where: { FileManager.default.isExecutableFile(atPath: $0) }) else { return nil }
        let proses = Process()
        proses.executableURL = URL(fileURLWithPath: cli)
        proses.arguments = ["usage", "--provider", "claude", "--format", "json", "--json-only"]
        var env = ProcessInfo.processInfo.environment
        env["PATH"] = "\(NSHomeDirectory())/.local/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin"
        proses.environment = env
        let keluaran = Pipe()
        proses.standardOutput = keluaran
        proses.standardError = FileHandle.nullDevice
        do { try proses.run() } catch { return nil }
        DispatchQueue.global().asyncAfter(deadline: .now() + 45) { if proses.isRunning { proses.terminate() } }
        let data = keluaran.fileHandleForReading.readDataToEndOfFile()
        proses.waitUntilExit()
        return data
    }

    private func olah(_ data: Data?) {
        guard let data = data else { pesan = "CodexBar CLI tidak ditemukan"; return }
        let json = try? JSONSerialization.jsonObject(with: data)
        let item = (json as? [[String: Any]])?.first ?? (json as? [String: Any])
        guard let pakai = item?["usage"] as? [String: Any] else {
            let galat = (item?["error"] as? [String: Any])?["message"] as? String
            pesan = galat ?? "Kuota Claude belum terbaca. Cek di CodexBar."
            sesi = nil; mingguan = nil
            return
        }
        func baca(_ kunci: String) -> Jendela? {
            guard let j = pakai[kunci] as? [String: Any], let terpakai = j["usedPercent"] as? Double else { return nil }
            let f = ISO8601DateFormatter()
            var tanggal: Date?
            if let teks = j["resetsAt"] as? String {
                tanggal = f.date(from: teks)
                if tanggal == nil {
                    f.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
                    tanggal = f.date(from: teks)
                }
            }
            return Jendela(sisa: max(0, 100 - terpakai), reset: tanggal)
        }
        sesi = baca("primary")
        mingguan = baca("secondary")
        pesan = sesi == nil && mingguan == nil ? "Data kuota Claude kosong" : ""
        diperbarui = Date()
    }
}

// ===== Tampilan panel =====
struct BarisKuota: View {
    let judul: String
    let data: Jendela
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(judul)
                Spacer()
                Text("sisa \(Int(data.sisa.rounded()))%").fontWeight(.semibold)
            }
            ProgressView(value: min(data.sisa, 100), total: 100).tint(data.sisa < 20 ? .red : warnaEmas)
            if let r = data.reset {
                Text("Reset " + format(r, "EEE HH.mm")).font(.system(size: 10)).opacity(0.6)
            }
        }.font(.system(size: 12))
    }
}

final class AnimasiPanel: ObservableObject {
    @Published var terbuka = false
}

struct PanelNotch: View {
    @ObservedObject var animasi: AnimasiPanel
    @ObservedObject var kuota: Kuota
    let tinggiPoni: CGFloat

    var body: some View {
        // mengembang dari notch dengan pegas, menutup lebih cepat
        let buka = animasi.terbuka
        let diam = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        return TimelineView(.periodic(from: .now, by: 1)) { konteks in isi(konteks.date) }
            .opacity(buka ? 1 : 0)
            .scaleEffect(x: buka || diam ? 1 : 0.5, y: buka || diam ? 1 : 0.12, anchor: .top)
            .animation(buka ? .spring(response: 0.42, dampingFraction: 0.72) : .easeIn(duration: 0.2), value: buka)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    func isi(_ kini: Date) -> some View {
        let berikut = waktuBerikut(kini)
        return VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("\(berikut.id) \(format(berikut.tanggal, "HH.mm"))")
                    .font(.system(size: 20, weight: .semibold)).foregroundColor(warnaEmas)
                Spacer()
                Text("\(hitungMundur(berikut.tanggal, kini)) lagi").font(.system(size: 13)).opacity(0.85)
            }
            KartuWaktu(daftar: jadwal(kini), berikut: berikut, lebar: 55)
            VStack(alignment: .leading, spacing: 8) {
                if let s = kuota.sesi { BarisKuota(judul: "Claude · sesi", data: s) }
                if let m = kuota.mingguan { BarisKuota(judul: "Claude · mingguan", data: m) }
                if !kuota.pesan.isEmpty { Text(kuota.pesan).font(.system(size: 11)).opacity(0.7) }
                if let d = kuota.diperbarui {
                    Text("Diperbarui " + format(d, "HH.mm")).font(.system(size: 10)).opacity(0.6)
                }
            }
            .padding(10)
            .background(Color.black.opacity(0.28))
            .cornerRadius(12)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 12)
        .padding(.top, tinggiPoni + 8)
        .padding(.bottom, 14)
        .frame(width: 390)
        .background(RoundedRectangle(cornerRadius: 24).fill(gradasiSenja).padding(.top, -24))
        .environment(\.colorScheme, .dark)
    }
}

// ===== Muncul saat kursor menyentuh notch =====
final class PengelolaNotch {
    let kuota = Kuota()
    private var panel: NSPanel?
    private var pemantau: Timer?
    private let animasi = AnimasiPanel()
    private var penutupan: DispatchWorkItem?

    func mulai() {
        kuota.muat(minimalJeda: 0)
        pemantau = Timer.scheduledTimer(withTimeInterval: 0.15, repeats: true) { [weak self] _ in self?.periksa() }
    }

    private func periksa() {
        kuota.muat(minimalJeda: 300)
        let tetikus = NSEvent.mouseLocation
        if let p = panel {
            if p.frame.insetBy(dx: -8, dy: -8).contains(tetikus) {
                // kursor kembali saat sedang menutup: buka lagi
                if let batal = penutupan { batal.cancel(); penutupan = nil; animasi.terbuka = true }
            } else if penutupan == nil {
                tutup()
            }
            return
        }
        guard let layar = NSScreen.screens.first(where: { $0.safeAreaInsets.top > 0 }) ?? NSScreen.screens.first else { return }
        let f = layar.frame
        let tinggi = max(layar.safeAreaInsets.top, 6)
        let zona = NSRect(x: f.midX - 100, y: f.maxY - tinggi, width: 200, height: tinggi + 2)
        if zona.contains(tetikus) { tampilkan(layar) }
    }

    private func tampilkan(_ layar: NSScreen) {
        kuota.muat(minimalJeda: 60)
        let isi = NSHostingView(rootView: PanelNotch(animasi: animasi, kuota: kuota, tinggiPoni: max(layar.safeAreaInsets.top, 6)))
        // ruang cukup untuk dua baris kuota walaupun data belum selesai dimuat
        let ukuran = NSSize(width: 430, height: max(isi.fittingSize.height, 310) + 16)
        let p = NSPanel(contentRect: NSRect(x: layar.frame.midX - ukuran.width / 2, y: layar.frame.maxY - ukuran.height,
                                            width: ukuran.width, height: ukuran.height),
                        styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        let wadah = NSView(frame: NSRect(origin: .zero, size: ukuran))
        isi.frame = wadah.bounds
        isi.autoresizingMask = [.width, .height]
        wadah.addSubview(isi)
        p.contentView = wadah
        p.isOpaque = false
        p.backgroundColor = .clear
        p.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        p.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        p.orderFrontRegardless()
        panel = p
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.02) { self.animasi.terbuka = true }
    }

    private func tutup() {
        animasi.terbuka = false
        let kerja = DispatchWorkItem { [weak self] in
            self?.panel?.orderOut(nil)
            self?.panel = nil
            self?.penutupan = nil
        }
        penutupan = kerja
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.22, execute: kerja)
    }
}
