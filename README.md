# Belanjaku — Belanja & Keuangan Harian

**Website:** https://belanjaku-nu.vercel.app  
**Source:** https://github.com/wareflowstock/Belanjaku

Website belanja sayur, catatan uang masuk/keluar, dan tabungan. Dibangun dengan Vite + Supabase Auth + Supabase Postgres, siap deploy Vercel.

## Fitur
- Login/daftar menggunakan Supabase Auth email dan password.
- Katalog sayur, pencarian, kategori, pengurutan harga, keranjang belanja.
- Checkout tersimpan sebagai order dan transaksi pengeluaran melalui RPC database.
- Keuangan: saldo, pemasukan, pengeluaran, transaksi, dan ekspor CSV.
- Tabungan: setoran, penarikan, target dan riwayat.
- Data tersinkron ke Supabase; akses data dipisahkan per user menggunakan RLS.
- Responsif untuk ponsel dan desktop, tema biru/hijau/merah dan logo Belanjaku.

## Konfigurasi
Buat environment variables di Vercel atau file `.env.local` untuk lokal:
```
VITE_SUPABASE_URL=https://YOUR_PROJECT.supabase.co
VITE_SUPABASE_PUBLISHABLE_KEY=sb_publishable_xxx
```
Publishable key boleh berada di frontend, tetapi semua tabel exposed wajib memakai RLS. Jangan pernah menaruh service-role/secret key di browser.

## Lokal
```bash
npm install
npm run dev
```

## Build
```bash
npm run build
npm run preview
```

Vercel build command: `npm run build`; output directory: `dist`.

## Database
Migration `belanjaku_app_schema` telah dipasang di proyek Supabase Belanjaku. Tabel: `orders`, `transactions`, `savings_goals`. Semua menggunakan RLS dengan kepemilikan berdasarkan `auth.uid()`. Checkout memakai fungsi `checkout_order` agar order dan pengeluaran tersimpan bersama dalam satu transaksi database.

Harga sayur di katalog adalah contoh, sesuaikan sebelum digunakan untuk jual-beli riil. Website belum terhubung dengan payment gateway atau layanan kurir.
