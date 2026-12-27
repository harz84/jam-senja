import SwiftUI
import CoreLocation

// ===== Deteksi lokasi lewat layanan lokasi macOS =====
final class Lokasi: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let bersama = Lokasi()
    @Published var status = ""
    private let pengelola = CLLocationManager()
    private let pencariNama = CLGeocoder()
    private var menunggu = false

    private override init() {
        super.init()
        pengelola.delegate = self
        pengelola.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func deteksi() {
        menunggu = true
        status = "Mencari lokasi…"
        lanjut()
    }

    private func lanjut() {
        guard menunggu else { return }
        switch pengelola.authorizationStatus {
        case .notDetermined:
            pengelola.requestWhenInUseAuthorization()
        case .denied, .restricted:
            menunggu = false
            status = "Izin lokasi ditolak. Aktifkan di System Settings > Privacy & Security > Location Services."
        default:
            pengelola.requestLocation()
        }
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        lanjut()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        menunggu = false
        status = "Lokasi gagal dibaca. Pastikan Wi-Fi dan Location Services aktif."
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard menunggu, let posisi = locations.last else { return }
        menunggu = false
        var data = Setelan.bersama.data
        data.lintang = (posisi.coordinate.latitude * 10000).rounded() / 10000
        data.bujur = (posisi.coordinate.longitude * 10000).rounded() / 10000
        data.zona = TimeZone.current.identifier
        data.namaLokasi = "Lokasi saat ini"
        Setelan.bersama.data = data
        status = "Lokasi diperbarui"

        // nama kota memerlukan internet; koordinat di atas tetap dipakai jika gagal
        pencariNama.reverseGeocodeLocation(posisi) { hasil, _ in
            guard let tempat = hasil?.first,
                  let nama = tempat.locality ?? tempat.subAdministrativeArea else { return }
            DispatchQueue.main.async { Setelan.bersama.data.namaLokasi = nama }
        }
    }
}
