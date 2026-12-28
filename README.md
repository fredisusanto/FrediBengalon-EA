# Cenli Strategy — Robot Trading MT5 (Demo Saja)

Robot Expert Advisor MT5 bernama **Cenli Strategy** untuk Fredi Susanto, menerapkan
**Teknik 3EMA Expert** dari Ms. Cenli Yani (Didimax), sesuai video TikTok
https://www.tiktok.com/@cenliyani/video/7675643222772829447
("Simple tapi profitable, Winrate 90%", bio: "Edukasi Gratis Teknik 3EMA EXPERT akurasi 90%")
dan materi publik pendukungnya.

> **Peringatan jujur:** angka "winrate/akurasi 90%" adalah **klaim promosi** pembuat materi,
> **bukan hasil yang terbukti** dan bukan jaminan robot ini. Robot ini belum terbukti profit.
> Wajib backtest dan forward-test di akun **demo** dulu. Trading forex/emas berisiko rugi,
> bisa kehilangan seluruh modal. Robot ini **terkunci demo**: di akun real EA menolak jalan.

## Strategi yang diekstrak (sejujurnya)

Tiga Exponential Moving Average:

| EMA | Fungsi |
|---|---|
| EMA 8 | Cepat — timing/entry, area pullback |
| EMA 21 | Momentum |
| EMA 125 | Tren utama |

Urutan wajib: **Tren → Pullback (koreksi) → Konfirmasi → Entry**. Jangan entry hanya
karena harga menyentuh EMA; tunggu candle konfirmasi **close**.

**BUY** bila semua terpenuhi:
1. Harga di atas EMA 125 dan EMA 8 > EMA 21 (tren + momentum naik).
2. Harga pullback/koreksi menyentuh area EMA 8–EMA 21 tanpa menembus EMA 125.
3. Candle konfirmasi bullish close kembali di atas EMA 8, body cukup besar
   (opsional: rejection wick / bullish engulfing).

**SELL** kebalikannya: harga di bawah EMA 125, EMA 8 < EMA 21, pullback naik ke area
EMA 8–EMA 21 (contoh di seminar: GBPUSD H1, harga sentuh MA 8 dulu sebelum sell),
lalu candle konfirmasi bearish close di bawah EMA 8.

Pilihan timeframe menurut materi:
- **Intraday (default robot):** tren H4, setup/entry H1, target gerakan lebih panjang.
- **Scalping:** tren H1, setup/entry M30, target kecil-cepat.
  Ubah `InpTrendTF = PERIOD_H1` dan `InpEntryTF = PERIOD_M30`.

Simbol yang disebut materi: XAUUSD (emas), GBPUSD, pasangan mata uang lain, minyak.
Mulai dari **XAUUSD** dan **GBPUSD** di demo, satu chart per simbol.

## Cara pasang di MT5 (demo)

1. Buka MT5, login akun **demo** Anda sendiri (jangan kirim kata sandi ke siapa pun).
2. Menu **File → Open Data Folder → MQL5 → Experts**, salin `CenliStrategy.mq5` ke sana.
3. Buka **MetaEditor** (F4), buka file itu, tekan **Compile** (F7). Harus 0 error.
4. Kembali ke MT5, panel **Navigator → Expert Advisors**, refresh, seret
   **CenliStrategy** ke chart XAUUSD (atau GBPUSD) timeframe H1.
5. Centang **Allow Algo Trading**, klik tombol **Algo Trading** di toolbar sampai hijau.
6. Wajah EA di pojok kanan atas chart harus tersenyum/aktif. Cek tab **Experts/Journal**
   ada tulisan `CenliStrategy aktif (demo/tester)`.

## Cara backtest (wajib sebelum demo live)

1. MT5: **View → Strategy Tester** (Ctrl+R).
2. Expert: `CenliStrategy`, Symbol: `XAUUSD`, Period: `H1`,
   Modelling: **Every tick based on real ticks** bila tersedia.
3. Rentang minimal 1–2 tahun, deposit demo sesuai rencana (mis. 1000 USC untuk
   meniru Standard Cent, atau 1000 USD), leverage sesuai akun demo Anda.
4. Jalankan, lalu nilai: total net profit, profit factor, **maximal drawdown**,
   jumlah trade, winrate hasil backtest (bukan klaim 90%).
5. Ulangi untuk GBPUSD dan mode scalping (H1/M30). Jangan optimasi berlebihan
   (overfitting): parameter yang hanya bagus di satu periode biasanya gagal live.
6. Lolos backtest ≠ pasti profit. Lanjut forward-test demo minimal 2–4 minggu.

## Parameter utama

| Parameter | Default | Arti |
|---|---|---|
| `InpEntryTF` / `InpTrendTF` | H1 / H4 | Timeframe entry / tren |
| `InpEmaFast/Momentum/Trend` | 8 / 21 / 125 | Periode EMA teknik 3EMA |
| `InpPullbackAtr` | 0.35 | Toleransi sentuhan pullback ke EMA8/21 (× ATR) |
| `InpPullbackBars` | 3 | Pullback dicek di berapa candle terakhir |
| `InpMinBodyRatio` | 0.45 | Body minimum candle konfirmasi |
| `InpRequireRejection` | false | true = wajib rejection/engulfing (lebih selektif) |
| `InpRiskPercent` | 0.5 | Risiko per trade % saldo (0 = lot tetap) |
| `InpFixedLot` / `InpMaxLot` | 0.01 / 0.10 | Lot tetap / batas lot pengaman |
| `InpSlAtrMult` | 1.5 | SL = 1,5 × ATR (atau di luar swing bila lebih jauh) |
| `InpTpRiskReward` | 1.5 | TP = 1,5 × jarak SL |
| `InpUseBreakeven` | true | SL geser ke breakeven setelah profit 1R |
| `InpUseTrailing` | false | Trailing stop ATR (opsional) |
| `InpMaxPositions` | 1 | Maks. posisi robot per simbol |
| `InpMaxDailyLossPct` | 2.0 | Stop entry bila rugi hari ini ≥ 2% |
| `InpMaxSpreadPoints` | 35 | Filter spread maksimum (points) |
| `InpStartHour`–`InpEndHour` | 7–23 | Jam trading waktu **server broker** |
| `InpMagic` | 20261228 | Magic number (bedakan bila pasang di banyak chart) |

Catatan spread: 35 points = 3,5 pip di GBPUSD 5-digit. Untuk XAUUSD sesuaikan
dengan spread demo Anda (cek Market Watch); naikkan bila robot tidak pernah entry
karena spread, turunkan bila spread sering melebar.

## Manajemen risiko bawaan

- Lot dihitung dari risiko % saldo dan jarak SL (tick value simbol), dibatasi `InpMaxLot`.
- SL selalu terpasang sejak order dibuka; TP berbasis risk-reward.
- Breakeven otomatis, trailing opsional, batas rugi harian, maks. 1 posisi per simbol.
- Filter spread dan jam trading server.
- Keputusan entry hanya sekali per candle entry, setelah candle konfirmasi close
  (tidak mengejar harga di tengah candle).

## Batasan yang harus diketahui

- Support/resistance manual dan penilaian "struktur pasar" di materi asli bersifat
  diskresioner; robot menggantinya dengan aturan mekanis di atas, jadi hasilnya
  **tidak identik** dengan trading manual Ms. Cenli.
- Berita besar (NFP, FOMC, CPI) tidak difilter otomatis; matikan EA menjelang berita
  besar bila tidak ingin entry saat volatilitas ekstrem.
- Akun real terkunci sesuai aturan tetap Fredi Susanto: demo/backtest saja.
  Membuka kunci real adalah keputusan terpisah yang harus eksplisit, setelah bukti
  demo cukup, dan tetap berisiko rugi.

## File

- `CenliStrategy.mq5` — source Expert Advisor, siap compile di MetaEditor.
- `README.md` — dokumen ini.
