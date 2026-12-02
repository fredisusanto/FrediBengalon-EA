# FREDI BENGALON V1 — Expert Advisor MT5

**Pemilik & Hak Cipta:** Fredy Susanto — Bengalon, Kutai Timur, Kalimantan Timur, Indonesia
**Kontak langsung:** [Chat WhatsApp Fredy Susanto](https://wa.me/6285227600408) — tampilan nomor di dashboard ditulis **o852276oo4o8** (angka 0 = huruf o, anti-scraping)

Expert Advisor (robot trading) untuk **MetaTrader 5**, hasil pengembangan dan validasi independen
dari basis *Quantum Resistance v3.85* dengan mode Momentum.

---

## 📊 HASIL UJI BACKTEST (data riil, server Exness, kualitas riwayat 100%)

| Uji | Periode | Simbol/TF | Trade | Winrate | Profit Factor | Net Profit | Max DD |
|---|---|---|---|---|---|---|---|
| Uji 1 bulan | 20 Okt–20 Nov 2026 | XAUUSDc M15 | 11 | **63,64%** | **3,07** | +4,66% | 1,51% |
| Uji 3 bulan | 20 Agu–20 Nov 2026 | XAUUSDc M15 | 22 | 54,55% | 1,90 | +5,39% | 2,15% |
| Uji 6 bulan | 20 Mei–20 Nov 2026 | XAUUSDc M15 | 39 | 46,15% | 1,39 | +4,86% | 3,08% |
| Validasi kompilasi ulang | 20 Okt–20 Nov 2026 | XAUUSDc M15 | 11 | 63,64% | 3,07 | +4,66% | 1,51% |

**Karakter robot:** selektif (±0,5–1 entry/hari, sesi 06–15 server time), SL otomatis di setiap
trade (ATR×1,5 + buffer), TP = 1,5× risiko (RR 1:1,5), lot otomatis menyesuaikan saldo (AutoLot/compounding).

## ⚠️ DISCLAIMER WAJIB DIBACA

> **Hasil backtest BUKAN jaminan hasil masa depan.** Angka di atas adalah hasil pengujian historis
> pada kondisi data tertentu. Kinerja live dapat berbeda karena spread, slippage, dan perubahan
> kondisi pasar. Trading forex/CFD berisiko tinggi — jangan gunakan dana yang tidak siap Anda rugikan.
> Tidak ada jaminan profit, dari EA ini maupun EA mana pun.

## 📦 ISI REPOSITORY

| File | Keterangan |
|---|---|
| `FrediBengalonV1-Demo.ex5` | **EA versi DEMO** — hanya untuk akun demo MT5, masa pakai 6 bulan sejak dipasang, tidak dapat diedit |
| `SET/validasi-1bln.set` | Setting teruji (risiko 2% per trade) |
| `LICENSE` | Ketentuan kepemilikan & lisensi |
| `docs/` | Rincian laporan pengujian |

## 🧪 VERSI DEMO (file ini)

Versi yang dibagikan gratis di repository ini adalah **versi demo**:
- ✅ Berjalan penuh di **akun demo** MT5
- ⏱️ Masa pakai **6 bulan** sejak pertama dipasang
- ❌ Tidak berjalan di akun real
- 💼 **Versi penuh** (akun real, lisensi per akun): **$50 / 6 bulan** atau **$80 perpetual** — hubungi pemilik via WhatsApp di atas. Lisensi terkunci ke nomor akun pembeli.

## 🔧 CARA PASANG

1. Salin `FrediBengalonV1-Demo.ex5` ke folder `MQL5\Experts\` MT5 Anda
2. Restart MT5, buka chart XAUUSDc (atau simbol lain) timeframe M15
3. Pasang EA, aktifkan **Algo Trading**
4. Muat setting dari `SET/validasi-1bln.set`
5. Indikator pendukung `Momentum_Candle_Fredi_Susanto` wajib tersedia di `MQL5\Indicators\`

## ©️ LISENSI & KEPEMILIKAN

EA ini adalah milik **Fredy Susanto** (lihat LICENSE). Identitas pemilik tertanam di dalam
program dan tampil di dashboard chart (pojok kanan bawah). File yang diedarkan adalah versi
terkompilasi (.ex5) — source code TIDAK disertakan dan tidak diperkenankan dibongkar,
diubah, atau didistribusikan ulang tanpa izin tertulis pemilik.
