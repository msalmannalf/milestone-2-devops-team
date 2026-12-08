# Laporan Network Security — Anggota 1

## 1. Informasi Sistem & Jaringan VM
- **OS:** Ubuntu 26.04.1 LTS (WSL2)
- **Interface Utama:** `eth0`
- **IP Address VM:** `172.24.52.22/20` (Gateway: `172.24.48.1`)
- **Service Database:** `mariadb` (`127.0.0.1:3306`)

## 2. Ringkasan Implementasi
1. **Isolasi Database:** `bind-address` pada `/etc/mysql/mariadb.conf.d/50-server.cnf` diatur ke `127.0.0.1` sehingga MariaDB hanya menerima koneksi lokal dan tidak listen di `0.0.0.0`.
2. **Firewall (`firewalld`):** Zona aktif `public` hanya mengizinkan `ssh`, `http`, `https`, dan `dhcpv6-client`. Port `3306/tcp` dipastikan tertutup dari jaringan publik.
3. **Simulasi Isolasi Namespace & Veth:** Dibuat namespace `db-isolated` (`10.200.1.2/24` pada `veth-db`) yang terhubung ke host (`10.200.1.1/24` pada `veth-host`). Uji ping dua arah berhasil dengan `0% packet loss`.
4. **Verifikasi Port:** Pemindaian `nmap` ke `172.24.52.22` mengonfirmasi port `3306` tidak terbuka pada interface jaringan VM.

## 3. Informasi untuk Anggota Lain
- **Anggota 3:** Service database yang digunakan adalah `mariadb`, berjalan pada loopback `127.0.0.1:3306`.
- **Anggota 4:** IP VM adalah `172.24.52.22`. Port publik yang diizinkan hanya `22` (SSH), `80` (HTTP), dan `443` (HTTPS).
