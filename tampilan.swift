import SwiftUI

// ===== Jam desktop dengan lintasan matahari =====
struct Lintasan: View {
    let hari: [Waktu]
    let kini: Date

    // posisi mendatar: dari 45 menit sebelum Subuh sampai 45 menit setelah Isya
    func x(_ t: Date, _ w: CGFloat) -> CGFloat {
        let awal = hari[0].tanggal.addingTimeInterval(-2700)
        let akhir = hari[5].tanggal.addingTimeInterval(2700)
        let p = t.timeIntervalSince(awal) / akhir.timeIntervalSince(awal)
        return 24 + (w - 48) * CGFloat(min(1, max(0, p)))
    }

    // tinggi matahari: di atas cakrawala antara Terbit dan Maghrib
    func y(_ t: Date, _ h: CGFloat) -> CGFloat {
        let cakrawala = h - 36
        let terbit = hari[1].tanggal
        let terbenam = hari[4].tanggal
        if t >= terbit && t <= terbenam {
            let p = t.timeIntervalSince(terbit) / terbenam.timeIntervalSince(terbit)
            return cakrawala - CGFloat(sin(p * .pi)) * (cakrawala - 28)
        }
        let jauh = t < terbit ? terbit.timeIntervalSince(t) : t.timeIntervalSince(terbenam)
        return cakrawala + CGFloat(min(1, jauh / 5400)) * 18
    }

    func titik(_ t: Date, _ w: CGFloat, _ h: CGFloat) -> CGPoint {
        CGPoint(x: x(t, w), y: y(t, h))
    }

    func garis(_ w: CGFloat, _ h: CGFloat) -> Path {
        let awal = hari[0].tanggal.addingTimeInterval(-2700)
        let rentang = hari[5].tanggal.addingTimeInterval(2700).timeIntervalSince(awal)
        return Path { jalur in
            jalur.move(to: titik(awal, w, h))
            for i in 1...120 {
                jalur.addLine(to: titik(awal.addingTimeInterval(rentang * Double(i) / 120), w, h))
            }
        }
    }

    var body: some View {
        GeometryReader { geo in
            isi(geo.size.width, geo.size.height)
        }
    }

    func isi(_ w: CGFloat, _ h: CGFloat) -> some View {
        let siang = kini >= hari[1].tanggal && kini <= hari[4].tanggal
        let lima = hari.filter { $0.id != "Terbit" }
        return ZStack {
            Path { j in
                j.move(to: CGPoint(x: 12, y: h - 36))
                j.addLine(to: CGPoint(x: w - 12, y: h - 36))
            }.stroke(Color.white.opacity(0.18), lineWidth: 1)
            garis(w, h).stroke(Color.white.opacity(0.5), style: StrokeStyle(lineWidth: 1.5, dash: [4, 5]))
            ForEach(lima) { wkt in
                let p = titik(wkt.tanggal, w, h)
                let bawah = wkt.id == "Subuh" || wkt.id == "Isya"
                Circle().fill(wkt.tanggal <= kini ? warnaEmas : Color.white)
                    .frame(width: 7, height: 7).position(p)
                Text(wkt.id).font(.system(size: 11, weight: .medium))
                    .position(x: p.x, y: p.y + (bawah ? 13 : -13))
            }
            Circle().fill(siang ? warnaEmas : Color.white.opacity(0.85))
                .frame(width: siang ? 20 : 12, height: siang ? 20 : 12)
                .shadow(color: siang ? .orange : .white, radius: siang ? 14 : 6)
                .position(titik(kini, w, h))
        }
    }
}

struct Tampilan: View {
    @ObservedObject var setelan = Setelan.bersama

    var body: some View {
        TimelineView(.periodic(from: .now, by: 1)) { konteks in isi(konteks.date) }
    }

    func isi(_ kini: Date) -> some View {
        let hari = jadwal(kini)
        let berikut = waktuBerikut(kini)
        return VStack(spacing: 10) {
            Lintasan(hari: hari, kini: kini).frame(height: 170)
            Text(format(kini, "HH.mm")).font(.system(size: 84, weight: .semibold, design: .rounded))
            Text(format(kini, "EEEE, d MMMM yyyy") + " · " + setelan.data.namaLokasi).font(.system(size: 15))
            Text("\(berikut.id) dalam \(hitungMundur(berikut.tanggal, kini))")
                .font(.system(size: 14, weight: .medium)).foregroundColor(warnaEmas)
            KartuWaktu(daftar: hari, berikut: berikut, lebar: 82)
        }
        .foregroundColor(.white)
        .padding(20)
        .frame(width: 580)
        .background(gradasiSenja)
        .cornerRadius(28)
    }
}
