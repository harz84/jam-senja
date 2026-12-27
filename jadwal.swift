import SwiftUI

// ===== Pengaturan (disimpan otomatis, diubah lewat menu 🌅 > Pengaturan) =====
let urutanWaktu = ["Subuh", "Terbit", "Dzuhur", "Ashar", "Maghrib", "Isya"]
let koreksiBawaan = ["Subuh": 2, "Terbit": -2, "Dzuhur": 3, "Ashar": 2, "Maghrib": 2, "Isya": 2]

struct DataSetelan: Codable, Equatable {
    var namaLokasi = "Monas, Jakarta"
    var lintang = -6.1754
    var bujur = 106.8272
    var zona = "Asia/Jakarta"
    var sudutSubuh = 20.0   // kriteria Kemenag
    var sudutIsya = 18.0
    var koreksi = koreksiBawaan
    var tampilkanJam = true
    var lokasiOtomatis: Bool? = nil   // opsional agar pengaturan lama tetap terbaca
}

final class Setelan: ObservableObject {
    static let bersama = Setelan()
    @Published var data: DataSetelan {
        didSet {
            if let j = try? JSONEncoder().encode(data) { UserDefaults.standard.set(j, forKey: "setelan") }
        }
    }
    private init() {
        let tersimpan = UserDefaults.standard.data(forKey: "setelan")
        data = tersimpan.flatMap { try? JSONDecoder().decode(DataSetelan.self, from: $0) } ?? DataSetelan()
    }
}

// ===== Perhitungan waktu dari posisi matahari =====
struct Waktu: Identifiable { let id: String; let tanggal: Date }

var zona: TimeZone { TimeZone(identifier: Setelan.bersama.data.zona) ?? .current }
var kalender: Calendar { var k = Calendar(identifier: .gregorian); k.timeZone = zona; return k }

func rad(_ d: Double) -> Double { d * .pi / 180 }
func der(_ r: Double) -> Double { r * 180 / .pi }
func norm(_ x: Double, _ m: Double) -> Double { let r = x.truncatingRemainder(dividingBy: m); return r < 0 ? r + m : r }

func jadwal(_ hari: Date) -> [Waktu] {
    let s = Setelan.bersama.data
    let awal = kalender.startOfDay(for: hari)
    let tz = Double(zona.secondsFromGMT(for: awal)) / 3600
    let d: Double = awal.addingTimeInterval(12 * 3600).timeIntervalSince1970 / 86400 + 2440587.5 - 2451545.0
    let g: Double = rad(norm(357.529 + 0.98560028 * d, 360))
    let q: Double = norm(280.459 + 0.98564736 * d, 360)
    let koreksiG: Double = 1.915 * sin(g) + 0.020 * sin(2 * g)
    let l: Double = rad(norm(q + koreksiG, 360))
    let e: Double = rad(23.439 - 0.00000036 * d)
    let ra: Double = norm(der(atan2(cos(e) * sin(l), cos(l))) / 15, 24)
    let dek: Double = asin(sin(e) * sin(l))
    var eqt: Double = q / 15 - ra
    if eqt > 12 { eqt -= 24 }
    if eqt < -12 { eqt += 24 }
    let zuhur: Double = 12 + tz - s.bujur / 15 - eqt
    let lat: Double = rad(s.lintang)
    func selisih(_ tinggi: Double) -> Double {
        let atas: Double = sin(rad(tinggi)) - sin(lat) * sin(dek)
        let bawah: Double = cos(lat) * cos(dek)
        return der(acos(min(1, max(-1, atas / bawah)))) / 15
    }
    let tinggiAshar: Double = der(atan(1 / (1 + tan(abs(lat - dek)))))
    var jam: [String: Double] = [:]
    jam["Subuh"] = zuhur - selisih(-s.sudutSubuh)
    jam["Terbit"] = zuhur - selisih(-0.833)
    jam["Dzuhur"] = zuhur
    jam["Ashar"] = zuhur + selisih(tinggiAshar)
    jam["Maghrib"] = zuhur + selisih(-0.833)
    jam["Isya"] = zuhur + selisih(-s.sudutIsya)
    return urutanWaktu.map { nama in
        let j: Double = jam[nama] ?? zuhur
        let menit: Double = nama == "Terbit" ? floor(j * 60) : ceil(j * 60)
        let total: Double = menit + Double(s.koreksi[nama] ?? 0)
        return Waktu(id: nama, tanggal: awal.addingTimeInterval(total * 60))
    }
}

func waktuBerikut(_ kini: Date) -> Waktu {
    let besok = kalender.date(byAdding: .day, value: 1, to: kini)!
    let semua = jadwal(kini) + jadwal(besok)
    return semua.first { $0.id != "Terbit" && $0.tanggal > kini } ?? semua[semua.count - 1]
}

func hitungMundur(_ sampai: Date, _ dari: Date) -> String {
    let sisa = max(0, Int(sampai.timeIntervalSince(dari)))
    return "\(sisa / 3600) j \(sisa % 3600 / 60) m"
}

func format(_ d: Date, _ pola: String) -> String {
    let f = DateFormatter()
    f.locale = Locale(identifier: "id_ID"); f.timeZone = zona; f.dateFormat = pola
    return f.string(from: d)
}

// ===== Warna tema senja =====
let warnaEmas = Color(red: 1.0, green: 0.76, blue: 0.40)
let gradasiSenja = LinearGradient(colors: [Color(red: 0.12, green: 0.07, blue: 0.18),
                                           Color(red: 0.42, green: 0.15, blue: 0.20),
                                           Color(red: 0.80, green: 0.38, blue: 0.20)],
                                  startPoint: .top, endPoint: .bottom)

struct KartuWaktu: View {
    let daftar: [Waktu]
    let berikut: Waktu
    let lebar: CGFloat
    var body: some View {
        HStack(spacing: 6) {
            ForEach(daftar) { w in
                VStack(spacing: 3) {
                    Text(w.id).font(.system(size: 11)).opacity(0.85)
                    Text(format(w.tanggal, "HH.mm")).font(.system(size: 14, weight: .semibold))
                }
                .frame(width: lebar, height: 44)
                .background(w.tanggal == berikut.tanggal ? warnaEmas.opacity(0.9) : Color.white.opacity(0.12))
                .foregroundColor(w.tanggal == berikut.tanggal ? .black : .white)
                .cornerRadius(10)
            }
        }
    }
}
