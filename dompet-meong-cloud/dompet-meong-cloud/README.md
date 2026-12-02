# Dompet Meong — Edisi Cloud (Tugas Besar Komputasi Awan)

Aplikasi pencatatan keuangan (PWA) yang di-deploy di **2 VM Azure di belakang Azure Load Balancer**,
dengan database cloud **Supabase (PostgreSQL)**.

```
Pengguna (HP / laptop)
        │  http://<IP publik load balancer>
        ▼
Azure Load Balancer (Standard, health probe /health)
        ├──► VM-1  Ubuntu + nginx  (penanda pink)
        └──► VM-2  Ubuntu + nginx  (penanda biru)
                 │  HTTPS (REST API + Auth)
                 ▼
        Supabase: Auth + PostgreSQL (tabel transactions, wallets, RLS)
```

## Isi folder
| Folder / file | Isi |
|---|---|
| `app/` | Aplikasi web (index.html, sw.js, config.js, ikon) |
| `app/config.js` | **Isi URL dan anon key Supabase di sini** |
| `supabase/schema.sql` | Tabel, Row Level Security, view ringkasan, query demo |
| `deploy/setup-vm.sh` | Pasang nginx + aplikasi + `server-info.json` di satu VM |
| `deploy/update-app.sh` | Perbarui aplikasi di VM setelah `git pull` |
| `deploy/nginx-dompet-meong.conf` | Konfigurasi nginx (health check, header X-Served-By) |
| `deploy/tes-load-balancer.sh` | Bukti load balancer dari terminal |

## Langkah singkat
1. **Supabase**: buat project → SQL Editor → jalankan `supabase/schema.sql` →
   Authentication → Sign In / Providers → matikan *Confirm email* (agar demo lancar) →
   salin Project URL + anon/publishable key ke `app/config.js`.
2. **Azure**: buat 2 VM Ubuntu (B1s) di satu VNet, buka port 22 & 80.
3. Di **tiap VM**:
   ```bash
   git clone https://github.com/<akun>/<repo>.git dompet && cd dompet
   sudo bash deploy/setup-vm.sh VM-1 "#e85d8f"   # di VM 2: VM-2 "#4a8fe7"
   ```
4. **Azure Load Balancer** (Standard, public): backend pool = 2 VM, health probe HTTP `/health` port 80,
   load balancing rule TCP 80 → 80.
5. Buka `http://<IP load balancer>` → menu **Saya → Cloud**.

## Cara membuktikan saat demo
- **Database**: tambah transaksi di HP → buka Supabase *Table Editor* `transactions` → baris baru muncul.
  Buka di laptop, masuk akun yang sama → tekan *Sinkron sekarang* → transaksi muncul.
- **Load balancer**: pojok kanan atas menunjukkan VM yang melayani. Tombol *Tes load balancer* mengirim
  20 permintaan dan menampilkan pembagiannya ke VM-1 dan VM-2. Bisa juga dari terminal:
  `bash deploy/tes-load-balancer.sh <IP-LB>`.
- **Failover**: matikan nginx di VM-1 (`sudo systemctl stop nginx`) → tunggu ±15 detik →
  aplikasi tetap jalan dan semua permintaan ke VM-2.
