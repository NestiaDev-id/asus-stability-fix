# ASUS TUF Gaming A15 (FX506IU / FA506IU) - Idle Hard Lockup Fix & Power Stabilization

[![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%7C%2011%20%7C%20Linux%20(CachyOS)-blue.svg)](#)
[![Hardware](https://img.shields.io/badge/Hardware-AMD%20Ryzen%207%204800H%20%7C%20GTX%201660%20Ti-orange.svg)](#)
[![Status](https://img.shields.io/badge/Status-Tested%20%26%20Working-brightgreen.svg)](#)
[![License](https://img.shields.io/badge/License-MIT-green.svg)](#)

Dokumentasi lengkap, analisis akar masalah teknis (*root cause analysis*), serta paket skrip otomasi untuk mengatasi masalah **instant hard lockup / freezing total saat idle atau tugas ringan** pada laptop **ASUS TUF Gaming A15 FX506IU (FA506IU)**.

---

## 📋 Daftar Isi
1. [Spesifikasi Hardware Target](#-spesifikasi-hardware-target)
2. [Gejala Masalah (Symptom Profile)](#-gejala-masalah-symptom-profile)
3. [Hasil Forensik Log Sistem](#-hasil-forensik-log-sistem)
4. [Analisis Akar Masalah Teknis (Deep Technical Root Cause)](#-analisis-akar-masalah-teknis-deep-technical-root-cause)
5. [Solusi yang Diterapkan](#-solusi-yang-diterapkan)
   - [Opsi Lanjutan Tingkat Firmware (Smokeless-UMAF)](#-opsi-lanjutan-tingkat-firmware-smokeless-umaf---fallback-hardware-c-state)
6. [Struktur Berkas Repository](#-struktur-berkas-repository)
7. [Cara Penggunaan di Windows](#-cara-penggunaan-di-windows)
8. [Panduan untuk Pengguna Linux / CachyOS](#-panduan-untuk-pengguna-linux--cachyos)
9. [Disclaimer & Lisensi](#-disclaimer--lisensi)

---

## 💻 Spesifikasi Hardware Target

| Komponen | Spesifikasi Rinci |
| :--- | :--- |
| **Model Laptop** | ASUS TUF Gaming A15 FA506IU_FX506IU |
| **Prosesor (CPU)** | AMD Ryzen 7 4800H (8 Core / 16 Threads, Zen 2 Renoir APU 7nm Monolitik) |
| **Grafis Terintegrasi (iGPU)** | AMD Radeon Graphics (Vega 7) — *Tersambung langsung ke layar internal (eDP)* |
| **Grafis Diskrit (dGPU)** | NVIDIA GeForce GTX 1660 Ti Mobile 6GB — *Tersambung langsung ke port HDMI & Type-C DisplayPort* |
| **MUX Switch** | **TIDAK ADA** (Bypass melalui AMD display pipeline / Optimus) |
| **Penyimpanan (Storage)** | NVMe SSD: TEAM TM8FPK001T (Kontroler **Realtek RTS5772**, `VEN_10EC&DEV_5772`) + SATA HDD |
| **BIOS Teruji** | FA506IU.320 (Versi resmi terakhir dari ASUS) |

---

## ⚠️ Gejala Masalah (Symptom Profile)

Masalah ini memiliki pola unik yang sering mengecoh pengguna dan teknisi:

1. **Terjadi HANYA saat Beban Ringan atau Idle:**
   Laptop membeku total dalam hitungan menit saat digunakan untuk mengetik (Word), browsing (Chrome/Firefox), menonton video ringan, atau ditinggal diam (*idle*).
2. **Karakteristik Pembekuan Serentak (Instant Freeze):**
   - Layar internal laptop (eDP) dan monitor eksternal (HDMI) mati atau membeku serentak.
   - Seluruh port USB mati seketika (kursor mouse eksternal dan input keyboard berhenti merespons).
   - **Lampu indikator titik Caps Lock mati / membeku total** dan tidak dapat diubah statusnya (*toggle*), menandakan *Interrupt Service Routine* (ISR) CPU telah berhenti mengeksekusi instruksi.
   - **Hanya lampu RGB keyboard bawaan yang tetap menyala**, karena sirkuit backlight ditenagai langsung oleh rel daya *Always-On* dari Embedded Controller (EC - ITE IT5570).
   - Laptop harus dimatikan paksa dengan menahan tombol power selama 10 detik.
3. **100% AMAN dan STABIL saat Gaming Berat atau di Menu BIOS:**
   - Laptop dapat dipakai bermain game berat (misal: Cyberpunk 2077, GTA V) selama 2–3 jam nonstop tanpa pernah *freeze*.
   - Laptop dibiarkan semalaman di menu BIOS setup tidak pernah membeku.
4. **Instal Ulang OS Tidak Menyelesaikan Masalah:**
   *Clean install* Windows 10 maupun Windows 11 tidak menghilangkan gejala ini karena akar masalah berada pada perilaku manajemen daya di tingkat transisi hardware.

---

## 🔍 Hasil Forensik Log Sistem

Berdasarkan audit Event Viewer Windows sebelum force shutdown:

### 1. Microsoft-Windows-Kernel-Power (Event ID 41)
- `BugcheckCode`: **`0 (0x0)`**
- `BugcheckParameter1`: **`0x0`**
- `PowerButtonTimestamp`: **`0`**
> **Arti Diagnostik:** Sistem **TIDAK mengalami BSOD (Blue Screen of Death)**. Nilai 0 membuktikan bahwa prosesor mengalami *hardware execution stall* mendadak di mana instruksi CPU berhenti sebelum kernel Windows sempat memicu exception handler atau menulis file crash dump (`minidump.dmp`).

### 2. WHEA-Logger (Event ID 47 - Machine Check Architecture)
- Tercatat galat berkala: `A corrected hardware error has occurred. Component: Memory / Cache Hierarchy (CMC/MCA)`.
> **Arti Diagnostik:** Terjadi galat transmisi data pada bus Infinity Fabric / Cache akibat voltase marjinal yang awalnya masih bisa dikoreksi oleh logika ECC internal AMD. Saat voltase turun lebih jauh saat idle, galat berubah menjadi fatal *hang*.

---

## 🧠 Analisis Akar Masalah Teknis (Deep Technical Root Cause)

Fenomena ini dipicu oleh **kombinasi 2 faktor arsitektural utama**:

### Faktor 1: $V_{\min}$ Voltage Droop pada Blok SoC & Infinity Fabric Renoir
Ryzen 7 4800H adalah prosesor berdesain monolitik di mana Core CPU, Memory Controller, USB Host Controller (xHCI), dan PCIe Root Port berbagi interkoneksi **Infinity Fabric (FCLK)** dengan rel tegangan $VDDCR\_SOC$ dan $VDDCR\_VDD$.

```
[Beban Ringan / Idle] 
       │
       ▼
[AMD SMU menurunkan P-State & clock Infinity Fabric]
       │
       ▼
[Core CPU bertransisi ke mode hemat daya C6 (CC6 / PC6)]
       │
       ▼
[Voltage Undershoot / Droop sesaat: Tegangan rel SoC jatuh di bawah Vmin (~0.70V)]
       │
       ▼
┌────────────────────────────────────────────────────────────────────────┐
│                   INFINITY FABRIC (FCLK) STALL / FREEZE                │
├───────────────────────────────────┬────────────────────────────────────┤
│ • USB xHCI Controller mati        │ • PCIe Root Complex ke GPU putus   │
│   (Mouse & keyboard eksternal mati)│   (HDMI ke GTX 1660 Ti mati)       │
│ • Interrupt Handling terhenti     │ • Scanout pipeline RAM macet       │
│   (Titik Caps Lock mati/beku)     │   (Layar utama eDP ke iGPU beku)   │
└───────────────────────────────────┴────────────────────────────────────┘
       │
       ▼
[INSTANT HARD LOCKUP - Bugcheck 0x0 / Tanpa BSOD / Tanpa Dump]
```

- **Mengapa saat Gaming Aman?** Beban grafis dan komputasi tinggi memaksa AMD SMU menahan prosesor pada status performa $P_0 / C_0$ dengan voltase stabil tinggi ($1.05\text{V} - 1.25\text{V}$). Voltase tidak pernah menyentuh ambang batas kritis $V_{\min}$.
- **Mengapa di BIOS Aman?** Lingkungan BIOS Setup berjalan dalam mode eksekusi dasar ($C_0$ polling loop) tanpa inisialisasi manajemen daya ACPI C-States.

### Faktor 2: Bug Firmware APST pada Kontroler NVMe Realtek RTS5772
Drive SSD bawaan/terpasang menggunakan kontroler **Realtek RTS5772** (`VEN_10EC&DEV_5772`). Kontroler ini memiliki cacat kompatibilitas pada transisi daya otonom (**APST - Autonomous Power State Transition**). Ketika Windows meminta SSD masuk ke status daya ultra-rendah non-operasional ($PS_3 / PS_4$) setelah idle selama 200 ms, kontroler Realtek mengalami *bus timeout* dan memicu *kernel I/O hang* permanen.

---

## 🛠️ Solusi yang Diterapkan

Paket stabilisasi ini menerapkan strategi **non-destruktif** pada Windows Power Management (tanpa memodifikasi BIOS fisik atau alat voltase pihak ketiga yang tidak didukung arsitektur Renoir):

1. **Mengunci Processor Idle Disable (`IDLEDISABLE = 1`):**  
   Mencegah OS scheduler memanggil instruksi deep-sleep yang memicu penurunan drastis pada rel voltase prosesor.
2. **Menonaktifkan PCIe ASPM (`Link State Power Management = Off`):**  
   Menghilangkan transisi status hemat daya bus PCIe L0s/L1 pada profil baterai (DC) agar selaras dengan profil charger (AC).
3. **Mematikan NVMe APST & NOPPME secara Permanen:**  
   - Mengatur `NVMEPRIMARYIDLETIMEOUT` dan `Secondary Idle Timeout` ke `0 ms` (Disabled).
   - Mengunci `Primary & Secondary Latency Tolerance` ke `0 ms`.
   - Mengatur `NVMe NOPPME` ke `Off (0)`.
   *Hasil:* Kontroler Realtek NVMe dikunci pada status operasional penuh ($PS_0$), mengeliminasi crash bus timeout saat idle.
4. **Mencegah Spindown Disk Fisik (`DISKIDLE = 0`):**  
   Mengatur waktu mati hard disk / SSD ke 0 (Never).
5. **Mengunci AHCI LPM ke Active (`0`):**  
   Mencegah transisi agresif HIPM/DIPM pada bus SATA.

### ⚡ Opsi Lanjutan Tingkat Firmware (Smokeless-UMAF) - Fallback Hardware C-State

Pada unit laptop dengan kondisi degradasi silikon yang lebih tinggi (*aged silicon* atau kualitas *V/F binning* marjinal), penanganan di tingkat sistem operasi (OS) terkadang masih menyisakan pembekuan sporadis. Hal ini terjadi karena mikrokontroler **AMD SMU (System Management Unit)** di dalam prosesor tetap dapat mengeksekusi C-State C6 secara otonom di luar kontrol kernel OS.

Karena vendor ASUS menyembunyikan menu *AMD CBS* pada BIOS setup resmi (Aptio V), pengaturan tingkat firmware dapat diakses secara non-destruktif menggunakan bootloader EFI pihak ketiga bernama **Smokeless-UMAF (Universal Menu Access Form)**.

#### Parameter Kritis yang Perlu Diubah:
1. **`Power Supply Idle Control`**: Ubah dari `[Low Current Idle]` ke **`[Typical Current Idle]`**  
   * **Mengapa ini penting?** Ini adalah rekomendasi resmi teknis dari AMD untuk mengatasi fenomena *idle freeze* pada arsitektur Zen/Zen 2. Pengaturan `Typical Current Idle` memaksa modul regulator daya (VRM) motherboard untuk tidak mematikan fase daya atau menjatuhkan arus ke titik mendekati nol saat CPU idle, sehingga mengeliminasi *Vmin voltage droop*.
2. **`Global C-state Control`**: Ubah dari `[Auto]` / `[Enabled]` ke **`[Disabled]`**  
   * Mematikan instruksi transisi C-state paket secara permanen di tingkat mikrokode prosesor.

#### Langkah Eksekusi Singkat:
1. Siapkan flashdisk USB kosong, format ke filesystem **FAT32**.
2. Unduh rilis biner **Smokeless-UMAF** (Universal AMD Form Browser) dari repositori resminya di GitHub.
3. Ekstrak folder `EFI` langsung ke direktori *root* flashdisk (`USB:\EFI\BOOT\BOOTX64.EFI`).
4. Matikan laptop, nyalakan sambil menekan tombol `Esc` atau `F2` untuk masuk ke Boot Menu, lalu pilih booting dari Flashdisk.
5. Pada antarmuka Smokeless-UMAF, navigasikan ke:
   ```text
   Device Manager  -->  AMD CBS  -->  CPU Common Options
   ```
6. Cari opsi:
   - `Power Supply Idle Control` $\rightarrow$ Setel ke **`Typical Current Idle`**
   - `Global C-state Control` $\rightarrow$ Setel ke **`Disabled`**
7. Tekan `F10` untuk menyimpan konfigurasi (*Save*), lalu tekan `Esc` hingga keluar dan sistem akan me-reboot normal.

> **Catatan Keamanan:** Metode ini **TIDAK melakukan flash atau modifikasi file biner ROM BIOS**. Parameter ini hanya disimpan pada variabel NVRAM UEFI. Jika Anda ingin mengembalikannya ke setelan awal pabrikan, Anda cukup masuk ke BIOS ASUS (F2) dan memilih **Load Optimized Defaults (F9)**.

---

## 📂 Struktur Berkas Repository

```text
BACKUP_STABILISASI_FX506IU/
│
├── 1_Terapkan_Stabilisasi.bat      # Skrip batch 1-klik untuk menerapkan seluruh konfigurasi
├── 2_Lepas_Kembalikan_Default.bat  # Skrip batch pemulihan (rollback) ke setelan bawaan Windows
├── 3_Panduan_Migrasi_CachyOS.md    # Panduan parameter kernel & GPU switching untuk Linux
├── FX506IU_Stabil_PowerPlan.pow     # Berkas biner ekspor skema daya High Performance stabil
└── README.md                       # Dokumentasi teknis lengkap ini
```

---

## 🚀 Cara Penggunaan di Windows

### Cara 1: Menggunakan Skrip Batch (Direkomendasikan)
1. Unduh atau clone repository ini ke laptop Anda.
2. Klik kanan pada file **`1_Terapkan_Stabilisasi.bat`**.
3. Pilih **Run as administrator**.
4. Tunggu hingga muncul pesan *SELURUH PARAMETER STABILISASI TELAH BERHASIL DITERAPKAN!*.
5. Restart laptop Anda.

> **Catatan Pemulihan (Rollback):** Jika suatu saat Anda ingin mengembalikan seluruh pengaturan ke nilai default pabrik Windows, cukup klik kanan **`2_Lepas_Kembalikan_Default.bat`** dan pilih **Run as administrator**.

---

### Cara 2: Mengimpor Skema Daya Biner (`.pow`)
Jika Anda baru saja melakukan instalasi ulang bersih (*clean install*) Windows:
1. Buka Command Prompt / PowerShell sebagai Administrator.
2. Jalankan perintah:
   ```cmd
   powercfg -import "FX506IU_Stabil_PowerPlan.pow"
   ```
3. Buka Control Panel -> Power Options, lalu pilih skema daya yang baru diimpor.

---

## 🐧 Panduan untuk Pengguna Linux / CachyOS

Jika Anda berniat beralih ke Linux (misalnya **CachyOS / Arch Linux**), implementasikan parameter kernel ekuivalen berikut pada bootloader Anda:

### 1. Parameter Kernel Wajib (systemd-boot atau GRUB)
Tambahkan baris berikut ke parameter boot kernel Anda:
```text
nvme_core.default_ps_max_latency_us=0 pcie_aspm=off amd_iommu=on iommu=pt
```

*(Opsional: Jika masih mendapati gejala freeze saat idle di Linux, tambahkan pembatas C-state:)*
```text
processor.max_cstate=1
```

### 2. GPU Switching Tanpa MUX Switch (supergfxctl)
Karena port HDMI terhubung ke GTX 1660 Ti dan layar internal ke AMD Vega, aktifkan mode **Hybrid**:
```bash
sudo systemctl enable --now supergfxd
supergfxctl -m Hybrid
```

*Rincian lengkap langkah Linux dapat dibaca pada berkas [3_Panduan_Migrasi_CachyOS.md](3_Panduan_Migrasi_CachyOS.md).*

---

## 📄 Disclaimer & Lisensi

- Konfigurasi ini tidak melakukan *overclocking*, *overvolting*, atau modifikasi hardware berbahaya apa pun; seluruh parameter memanfaatkan antarmuka resmi manajemen daya Windows (`powercfg`) dan modul kernel standar.
- Lisensi di bawah [MIT License](LICENSE) — bebas dibagikan dan dimodifikasi untuk membantu sesama pengguna ASUS TUF A15 yang mengalami kendala serupa.
