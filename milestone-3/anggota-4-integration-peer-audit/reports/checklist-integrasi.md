# Checklist Integrasi: UK5 Milestone 3

Lingkungan: Ubuntu pada WSL2. Bukti Anggota 1-3 berasal dari mesin masing-masing; bukti replikasi dan uji Anggota 4 berasal dari distro Ubuntu 24.04 yang bersih.

| Area | Pemeriksaan | Status | Bukti |
|---|---|---|---|
| Network | DB tidak listen pada 0.0.0.0 | LULUS | anggota-1.../evidence/2_bind_address_3306.txt (127.0.0.1:3306) |
| Network | Port DB tidak terbuka di zona public | LULUS | anggota-1.../evidence/3_firewalld.txt (ports kosong; services http https ssh) |
| Namespace | db-isolated dan veth dapat diuji | LULUS | anggota-1.../evidence/4_namespace_veth.txt (ping dua arah 0% loss) |
| Hardening | Permission file sensitif sesuai kebijakan | LULUS | anggota-2.../evidence/02_permission.txt (600/600/644/644/440) |
| FIM | Baseline SHA-256 dibuat dan terlindungi | LULUS | anggota-2.../evidence/04_baseline_perm.txt (permission 600, root) |
| FIM | Perubahan file uji terdeteksi | LULUS | anggota-2.../evidence/08_deteksi_perubahan.txt (demo.txt: FAILED) |
| Monitoring | Health check exit code 0 saat sehat | LULUS | anggota-3.../evidence/E_6_health_pulih.txt |
| Monitoring | Health check exit code 1 saat gagal | LULUS | anggota-3.../evidence/E_5_health_db_mati.txt |
| Logging | Logrotate lolos pemeriksaan sintaks | LULUS | anggota-3.../evidence/B_logrotate.txt; anggota-4.../evidence/06_retest_logrotate_debug.txt (logrotate -d, tanpa error) |
| Resilience | Service lab pulih sesuai target | LULUS rubrik (<10 s); target materi (<5 s) tercapai setelah RestartSec=1 | anggota-3.../evidence/D_auto_restart.txt (5,6 detik); anggota-4.../evidence/05_e3_webapp_unit.txt (5,1 detik); anggota-4.../evidence/06_retest_auto_restart.txt (1,1 detik) |

## Catatan temuan
- Waktu pemulihan 5,6 detik (Anggota 3) dan 5,1 detik (distro bersih) karena RestartSec=5s di unit bawaan repo. Dengan RestartSec=1 terukur 1,1 detik. Severity rendah.
- Bukti auto-restart Anggota 3 bertanggal 3 Desember 2026, lebih lama dari bukti lain.
- E_4_gateway_db_mati.tx berekstensi salah (seharusnya .txt).
- configs Anggota 3 memuat dua file: stac dan stack.
- Output di 2_bind_address_3306.txt memuat nama file 50-server.cnfmb yang tidak ditemukan di disk (/etc/mysql/mariadb.conf.d/), kemungkinan salah ketik saat bukti dibuat; disarankan membuat ulang bukti dari output asli.
- Zona firewall public tidak terikat eksplisit ke interface (interfaces kosong); aturan berlaku lewat zona default. Port 3306 tetap tidak terbuka.
- health_check menampilkan "mysqld is alive" (mysqladmin ping tidak dibuat senyap). Kosmetik.
- Bukti logrotate -d (06_retest_logrotate_debug.txt) berasal dari lingkungan awal, bukan distro bersih.
