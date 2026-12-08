# Laporan Anggota 2: Security Hardening & File Integrity Monitoring

**Nama:** Nuharridha Najwa Sabrina
**Branch:** feat/anggota-2-hardening-fim
**Tanggal:** 2 Desember 2026

## 1. Tujuan
Menerapkan hardening otomatis pada VM Ubuntu lab, membuat baseline hash SHA-256 untuk file konfigurasi kritis, serta pemeriksaan integritas terjadwal dengan alert.

## 2. Hardening (`scripts/03_configure_sec.sh`)

### 2.1 Layanan legacy
Script menonaktifkan hanya layanan yang benar-benar ada:
| Layanan | Status di VM |
|---|---|
| telnet.socket | <Dinonaktifkan / Tidak ditemukan> |
| rsh.socket | <...> |
| rexec.socket | <...> |
| tftp.socket | <...> |
| avahi-daemon.service | <...> |

(Lihat `evidence/01_output_hardening.txt`)

### 2.2 Permission file sensitif
| File | Permission | Target |
|---|---|---|
| /etc/shadow | <600> | 600 |
| /etc/gshadow | <600> | 600 |
| /etc/passwd | <644> | 644 |
| /etc/group | <644> | 644 |
| /etc/sudoers | <440> | 440 |

(Lihat `evidence/02_permission.txt`)

### 2.3 Penguncian akun sistem
Akun sistem (bin, daemon, lp, dll.) sudah diperiksa, tetapi **penguncian tidak dimasukkan ke script** agar tidak mengganggu fungsi sistem. Keputusan penguncian akan dikonsultasikan dengan dosen sesuai kebijakan VM lab.

## 3. Baseline SHA-256
- Lokasi: `/var/lib/uk5-fim/sys_baseline.sha256` (permission 600, direktori 700, hanya root)
- File di baseline: <daftar file yang ADA, dari evidence/03_cek_file.txt>
- File tidak tersedia saat baseline dibuat: <daftar yang TIDAK ADA, misalnya webapp.service>
- Baseline **tidak diunggah** ke repository karena berisi metadata sistem.
- Hasil verifikasi awal: seluruh file `OK` (`evidence/05_check_normal.txt`).

## 4. Pemeriksaan integritas (FIM)
- Script: `/usr/local/sbin/check_integrity.sh` (salinan: `scripts/fim_check.sh`)
- Cara kerja: membandingkan file dengan baseline memakai `sha256sum --check`. Jika ada perubahan, alert dikirim ke syslog lewat `logger -p auth.alert`.
- Exit code: 0 = tidak ada perubahan, 1 = perubahan terdeteksi, 2 = baseline tidak ditemukan atau bukan root.
- Hasil uji normal: `[PASS] Tidak ada perubahan pada file baseline` (`evidence/06_fim_pass.txt`).

## 5. Penjadwalan
- File: `/etc/cron.d/uk5-fim` (salinan: `configs/uk5-fim.cron`)
- Jadwal: `0 * * * *` (setiap jam) sebagai root
- Status cron: <active (running)> (`evidence/07_cron.txt`)

## 6. Uji deteksi perubahan
Pengujian memakai file terpisah (`/var/lib/uk5-fim/demo.txt`), **tidak** mengubah file sistem.
| Kondisi | Hasil |
|---|---|
| Sebelum diubah | exit code 0 / OK |
| Setelah ditambah isi | `FAILED`, `WARNING: 1 computed checksum did NOT match` |

(Lihat `evidence/08_deteksi_perubahan.txt` dan log alert di `evidence/09_log_alert.txt`)

## 7. Informasi untuk anggota lain
- **Anggota 3:** baseline di `/var/lib/uk5-fim/sys_baseline.sha256`; FIM dijalankan lewat `sudo /usr/local/sbin/check_integrity.sh` dan otomatis tiap jam via cron.
- **Anggota 4:** bukti baseline normal ada di `evidence/05` dan `evidence/06`, bukti deteksi perubahan di `evidence/08` dan `evidence/09`.
- Jika path service/aplikasi berubah (misalnya `webapp.service` baru ada setelah deploy), baseline perlu dibuat ulang dan dikoordinasikan.

## 8. Kesimpulan
<2-3 kalimat: hardening berhasil diterapkan, permission sesuai target, FIM mampu mendeteksi perubahan, dan pemeriksaan berjalan otomatis tiap jam.>
