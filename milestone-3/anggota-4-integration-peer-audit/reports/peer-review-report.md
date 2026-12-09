# Peer Review Report: UK5 Milestone 3

## 1. Identitas

- Tim Pengembang (Auditee): Kelompok 3
- Tim Auditor: Snggota 4
- Tanggal dan waktu pengujian: 9 Desember 2026, sekitar 08:00-09:00 WIB
- IP target: 172.30.224.216 (IP milik mesin sendiri; bukan IP tim lain)
- Jenis audit: audit pada lingkungan sendiri (self-audit), karena IP WSL2 berada di belakang NAT sehingga tidak dapat dijangkau tim lain

Lingkungan pengujian:

- Ubuntu 24.04.5 LTS, distro WSL2 baru dan bersih (belum ada Nginx, MariaDB, atau webapp sebelum deploy)
- Kernel Linux 6.18.58.1-microsoft-standard-WSL2
- Distro WSL lama dihentikan selama pengujian, karena semua distro WSL2 berbagi satu jaringan (IP sama) dan port 80/3306 akan bentrok

Bukti berada di `evidence/`.

---

## 2. Hasil Uji Replikasi (`deploy.sh`)

| Item | Hasil |
|---|---|
| Perintah | `sudo bash ./deploy.sh` (dari repo `milestone-2-devops-team`) |
| Percobaan 1 | Gagal pada pengecekan awal: `.env` tidak ditemukan (log percobaan anggota lain, commit `20e6b12` di repo milestone-2) |
| Percobaan 2 | Berhasil sampai pesan "DEPLOY SELESAI" |
| Waktu eksekusi | 1 menit 50,957 detik |
| Prompt manual / intervensi | Tidak ada di dalam skrip. Satu-satunya langkah manual: menyalin `env.example` menjadi `.env` dan mengisi `DB_PASS` |
| Peringatan/error pada log | Tidak ada (`WARN`, `ERROR`, `CRITICAL`, `password` tidak ditemukan di log) |
| Kebocoran password di log | Tidak ada (`DB_PASS` tidak muncul di log) |

Evidence: `01_deploy.txt`, `01b_stack_check.txt`

Verifikasi setelah deploy:

- `nginx`, `webapp.service`, dan `mariadb` berstatus `active`
- `GET /health` menghasilkan HTTP 200 `{"status": "ok"}`
- MariaDB listen di `127.0.0.1:3306`; aplikasi listen di `127.0.0.1:8000`; hanya Nginx yang membuka `0.0.0.0:80`

---

## 3. Hasil Nmap

Perintah: `nmap -sT -sV -p 22,80,443,3306,5432,8000 172.30.224.216`

| Port | Status | Layanan |
|---|---|---|
| 22 | closed | ssh |
| 80 | open | http (nginx 1.24.0) |
| 443 | closed | https |
| 3306 | closed | mysql |
| 5432 | closed | postgresql |
| 8000 | closed | http-alt |

Evaluasi terhadap kebijakan:

- Port database (3306, 5432) tidak terbuka: sesuai kebijakan isolasi database
- Port aplikasi 8000 tidak terbuka dari luar: akses hanya lewat gateway Nginx
- Port 443 tertutup: tidak ada enkripsi pada lalu lintas ke gateway (lihat temuan 6)

Keterbatasan: pemindaian dilakukan dari mesin yang sama ke IP-nya sendiri, bukan dari mesin lain. Pada distro bersih ini, isolasi database berasal dari `bind-address` MariaDB dan aplikasi yang hanya mengikat loopback, bukan dari firewall (skrip `03_configure_sec.sh` hanya membuka port bila ufw/firewalld sudah aktif).

Evidence: `02_nmap_summary.txt`

---

## 4. Hasil ApacheBench

Endpoint: `http://172.30.224.216/health`

| Tahap | Failed | Requests per second | Time per request (mean) | Penilaian |
|---|---|---|---|---|
| `-n 100 -c 5` | 0 | 1082,05 | 4,6 ms | Lulus |
| `-n 1000 -c 20` | 0 | 694,84 | 28,8 ms | Lulus (target: failed 0, lebih dari 500 req/s, kurang dari 50 ms) |
| `-n 5000 -c 100` | 29 | 82,41 | 1213 ms | Tidak memenuhi target |

Pada beban penuh, waktu total 60,7 detik dan request terlama 60,7 detik. Persentil 99 sekitar 7,7 detik.

Diagnosis (`03b_ab_diagnosis.txt`):

- 29 respons HTTP 504 di `access.log`
- 29 pesan `upstream timed out (110: Connection timed out) while reading response header` di `error.log`
- Konfigurasi Nginx: `proxy_read_timeout 60s`, `proxy_send_timeout 60s`
- Server aplikasi: `ThreadingHTTPServer` dari `http.server` bawaan Python
- Antrean listen port 8000: `Send-Q` = 5
- Setelah beban selesai, ketiga service tetap `active` dan `/health` kembali 200 (sistem pulih tanpa restart)

Angka 29 pada ketiga sumber sama dan waktu terlama sesuai `proxy_read_timeout`. Penyebab yang konsisten dengan data: backend satu proses dengan antrean pendek kewalahan pada 100 koneksi bersamaan. Penyebab ini belum diisolasi dengan eksperimen terpisah.

Evidence: `03_ab_initial.txt`, `03_ab_medium.txt`, `03_ab_full.txt`, `03b_ab_diagnosis.txt`

Keterbatasan: klien dan server berada di mesin yang sama (WSL2), sehingga angka bersifat indikatif.

---

## 5. Hasil Chaos / Resilience

### 5.1 Database dihentikan

| Tahap | Status MariaDB | Respons `/health` |
|---|---|---|
| Sebelum | active | HTTP 200 |
| MariaDB dihentikan | stop | HTTP 200 |
| MariaDB dijalankan lagi | active | HTTP 200 |

Aplikasi (`app.py`) tidak memakai database sama sekali (tidak ada koneksi ke MariaDB di kodenya), sehingga skenario "gateway menampilkan 503 ramah saat database mati" tidak berlaku dan tidak dapat dibuktikan pada aplikasi ini.

Evidence: `04_e1_db_down.txt`

### 5.2 Pemulihan service setelah proses dimatikan paksa (`kill -9`)

| Kondisi | `Restart` | `RestartSec` | Waktu pemulihan |
|---|---|---|---|
| Konfigurasi bawaan repo | always | 5s | 5,1 detik (PID 4591 menjadi 11179) |
| Dengan drop-in `RestartSec=1` | always | 1s | 1,1 detik |

Target materi: kurang dari 5 detik. Rubrik: kurang dari 10 detik. Konfigurasi bawaan memenuhi rubrik namun tidak memenuhi target materi; dengan `RestartSec=1` kedua target terpenuhi. Drop-in dihapus setelah pengujian sehingga distro kembali ke kondisi bawaan repo.

Evidence: `05_e3_webapp_unit.txt`, `06_retest_auto_restart.txt`

### 5.3 Kapasitas storage

Uji file terbatas 64 MB pada `/tmp`, bukan simulasi disk penuh.

Evidence: `04_e2_storage.txt`

Sandboxing unit service (nilai positif): `User=webapp`, `ProtectSystem=strict`, `NoNewPrivileges=true`, `CapabilityBoundingSet=` kosong, `ReadWritePaths` dibatasi ke `/var/www/webapp/data` dan `/var/log/webapp`.

---

## 6. Temuan dan Rekomendasi

| No | Temuan | Severity | Evidence | Rekomendasi |
|---|---|---|---|---|
| 1 | Pada 100 koneksi bersamaan terjadi 29 respons 504, throughput turun ke 82 req/s, latensi hingga 60 detik | Sedang | `03_ab_full.txt`, `03b_ab_diagnosis.txt` | Gunakan server WSGI berproses jamak (misalnya gunicorn), perbesar antrean, perkecil `proxy_read_timeout`, dan terapkan rate limit di Nginx |
| 2 | Aplikasi tidak menggunakan database yang disediakan oleh `deploy.sh` | Rendah-Sedang | `app/app.py`, `04_e1_db_down.txt` | Hubungkan aplikasi ke database dan buat `/health` memeriksanya (balas 503 bila gagal), atau jelaskan bahwa database disiapkan untuk tahap berikutnya |
| 3 | Pemulihan service 5,1 detik karena `RestartSec=5s` | Rendah | `05_e3_webapp_unit.txt` | Turunkan menjadi 1-2 detik (terbukti 1,1 detik pada `06_retest_auto_restart.txt`) |
| 4 | Permintaan HEAD ke `/` dibalas `501 Unsupported method` | Rendah | `01b_stack_check.txt` | Tangani metode HEAD, atau gunakan GET untuk probe |
| 5 | `deploy.sh` mengharuskan `.env` disalin manual dan tidak jelas di dokumentasi | Rendah-Sedang | log percobaan 1 (commit `20e6b12`) | Cantumkan di README Quick Start atau otomatiskan dengan peringatan |
| 6 | Tidak ada HTTPS (port 443 closed) | Rendah-Sedang | `02_nmap_summary.txt` | Sediakan TLS, atau nyatakan di luar lingkup milestone |

Catatan kerapian dari integrasi hasil anggota lain (lihat `checklist-integrasi.md`): `E_4_gateway_db_mati.tx` berekstensi salah; `configs/` Anggota 3 berisi dua file (`stac` dan `stack`); waktu pemulihan 5,6 detik pada lingkungan Anggota 3 karena `RestartSec=5s`.

---

## 7. Kesimpulan

- Hasil keseluruhan: replikasi dari lingkungan bersih berhasil tanpa prompt manual di dalam skrip (satu langkah manual: `.env`). Isolasi database terbukti (3306 hanya di loopback dan tertutup pada pemindaian). Pada beban 5000 request dengan 100 koneksi bersamaan, sistem tidak memenuhi target (29 respons 504), namun pulih sendiri setelah beban selesai. Pemulihan service memenuhi rubrik dan memenuhi target materi setelah `RestartSec` diturunkan menjadi 1 detik.
- Risiko tersisa: kapasitas backend di bawah beban tinggi, tidak ada enkripsi pada gateway, dan aplikasi belum memakai database.
- Tindak lanjut: ganti server aplikasi, hubungkan `/health` ke database, turunkan `RestartSec`, dan dokumentasikan langkah `.env`.

Keterbatasan: audit dilakukan pada mesin sendiri di WSL2 (IP NAT), sehingga pemindaian dan uji beban bukan dari mesin lain dan peer audit antar tim belum dilakukan.
