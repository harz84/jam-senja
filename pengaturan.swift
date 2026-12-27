import SwiftUI

struct Pengaturan: View {
    @State private var d = Setelan.bersama.data
    @State private var status = ""
    @ObservedObject private var lokasi = Lokasi.bersama

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Deteksi lokasi") { lokasi.deteksi() }
                Text(lokasi.status).font(.caption).foregroundColor(.secondary)
            }
            Toggle("Deteksi otomatis saat aplikasi dibuka", isOn: Binding(
                get: { d.lokasiOtomatis ?? false },
                set: { d.lokasiOtomatis = $0 }))
            Form {
                TextField("Nama lokasi", text: $d.namaLokasi)
                TextField("Lintang", value: $d.lintang, format: .number.precision(.fractionLength(0...6)))
                TextField("Bujur", value: $d.bujur, format: .number.precision(.fractionLength(0...6)))
                Picker("Zona waktu", selection: $d.zona) {
                    Text("WIB").tag("Asia/Jakarta")
                    Text("WITA").tag("Asia/Makassar")
                    Text("WIT").tag("Asia/Jayapura")
                    if !["Asia/Jakarta", "Asia/Makassar", "Asia/Jayapura"].contains(d.zona) {
                        Text(d.zona).tag(d.zona)
                    }
                }
                TextField("Sudut Subuh", value: $d.sudutSubuh, format: .number)
                TextField("Sudut Isya", value: $d.sudutIsya, format: .number)
                Toggle("Tampilkan jam di desktop", isOn: $d.tampilkanJam)
            }
            Text("Koreksi menit").font(.headline)
            ForEach(urutanWaktu, id: \.self) { nama in
                Stepper(value: Binding(get: { d.koreksi[nama] ?? 0 }, set: { d.koreksi[nama] = $0 }), in: -30...30) {
                    Text("\(nama): \(d.koreksi[nama] ?? 0)")
                }
            }
            Text("Tekan Return setelah mengetik angka, lalu klik Simpan.").font(.caption).foregroundColor(.secondary)
            HStack {
                Button("Nilai awal") { d = DataSetelan(); status = "Belum disimpan" }
                Spacer()
                Text(status).font(.caption)
                Button("Simpan") { simpan() }.keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 360)
        .onReceive(Setelan.bersama.$data) { baru in
            // salin hasil deteksi ke formulir tanpa menimpa isian lain
            let lama = Setelan.bersama.data
            if baru.lintang != lama.lintang || baru.bujur != lama.bujur || baru.namaLokasi != lama.namaLokasi {
                d.lintang = baru.lintang
                d.bujur = baru.bujur
                d.zona = baru.zona
                d.namaLokasi = baru.namaLokasi
            }
        }
    }

    func simpan() {
        let sah = abs(d.lintang) <= 66 && abs(d.bujur) <= 180
            && d.sudutSubuh > 0 && d.sudutSubuh <= 25 && d.sudutIsya > 0 && d.sudutIsya <= 25
        if !sah { status = "Periksa koordinat atau sudut"; return }
        Setelan.bersama.data = d
        status = "Tersimpan"
    }
}
