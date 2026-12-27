# Jam Senja

Jam desktop dan panel notch bertema senja untuk macOS: jadwal sholat dan sisa kuota Claude.
Idenya terinspirasi unggahan @priawadi di Threads. Kode dan desain di sini dibuat sendiri.

## Fitur
- Jam desktop dengan lintasan matahari dan penanda lima waktu sholat
- Panel notch (arahkan kursor ke notch): waktu sholat berikutnya dan kuota Claude, dengan animasi pegas
- Label menu bar oranye berisi sisa kuota sesi 5 jam
- Pengaturan: lokasi (manual atau deteksi otomatis), zona waktu, sudut Subuh dan Isya, koreksi menit

## Desain
- Gradasi senja: ungu tua, merah bata, oranye; aksen emas untuk waktu berikutnya
- Panel mengembang dari notch; hanya memudar jika Reduce motion aktif

## Kebutuhan
- macOS 13 ke atas dan Command Line Tools (`xcode-select --install`)
- Untuk kuota: CodexBar (macOS 14 ke atas), `brew install --cask steipete/tap/codexbar`

## Cara memasang (untuk pemula)
1. Buka aplikasi **Terminal**.
2. Pasang alat pembangun, sekali saja: `xcode-select --install`
3. Di halaman repo ini klik **Code > Download ZIP**, lalu buka ZIP-nya di folder Downloads.
4. Jalankan: `bash ~/Downloads/jam-senja-main/build.command`
5. Buka menu di menu bar > **Pengaturan**, lalu klik **Deteksi lokasi** atau isi lokasi Anda. Lokasi bawaan: Monas, Jakarta.

Jangan pindahkan folder jika aplikasi sudah dipasang di Login Items.

## Lisensi
MIT, lihat berkas LICENSE.

## Alur kerja
1. Ubah berkas `.swift`
2. Jalankan `bash build.command` (membangun, menandatangani lokal, membuka aplikasi)
3. Periksa tampilan jam desktop, panel notch, dan menu bar
4. Commit dan push

## Susunan berkas
| Berkas | Isi |
|---|---|
| main.swift | Jendela, menu bar |
| jadwal.swift | Pengaturan, perhitungan waktu sholat, warna |
| tampilan.swift | Jam desktop |
| panel.swift | Panel notch dan pembacaan kuota |
| pengaturan.swift | Jendela pengaturan |
| lokasi.swift | Deteksi lokasi |

## Catatan jadwal sholat
Dihitung di Mac dengan kriteria Kemenag (Subuh -20, Isya -18) ditambah ihtiyat.
Ini bukan data resmi; cocokkan dengan jadwal masjid setempat.
