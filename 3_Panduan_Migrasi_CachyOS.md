# PANDUAN MIGRASI STABILITAS LINUX / CACHYOS
**Perangkat:** ASUS TUF Gaming A15 FX506IU (FA506IU_FX506IU)  
**Spesifikasi:** AMD Ryzen 7 4800H | NVIDIA GeForce GTX 1660 Ti Mobile (No MUX Switch)  
**SSD NVMe:** TEAM TM8FPK001T (Realtek RTS5772 Controller, `PCI\VEN_10EC&DEV_5772`)

---

## 1. Pemetaan Masalah & Solusi Ekuivalen (Windows -> Linux)

| Parameter di Windows | Mekanisme di Linux / CachyOS | Dampak & Alasan Teknis |
| :--- | :--- | :--- |
| **NVMe APST / NOPPME Disabled** | `nvme_core.default_ps_max_latency_us=0` | **Kritis / Wajib.** Kontroler Realtek RTS5772 membeku jika masuk ke status daya ultra-rendah non-operasional ($PS_3/PS_4$). Parameter ini mematikan APST pada driver NVMe kernel Linux. |
| **PCIe ASPM Off** | `pcie_aspm=off` atau `pcie_aspm.policy=performance` | Mencegah transisi status daya PCIe L0s/L1 yang memicu latensi bus pada APU Renoir. |
| **IDLEDISABLE = 1** | `processor.max_cstate=1` atau `idle=nomwait` | Mencegah CPU masuk ke deep hardware sleep C6 saat idle untuk menghindari $V_{\min}$ voltage droop. |
| **Dual GPU / Optimus Handling** | `supergfxctl` (Mode `Hybrid`) | Layar laptop (eDP) terhubung ke AMD iGPU; port HDMI & Type-C terhubung langsung ke GTX 1660 Ti. |
| **IOMMU Subsystem** | `amd_iommu=on iommu=pt` | Mencegah kegagalan alokasi memori DMA pada perangkat PCIe saat transisi daya. |

---

## 2. Langkah Konfigurasi Kernel Bootloader (CachyOS)

CachyOS menggunakan **systemd-boot** secara default (atau **GRUB** jika dipilih saat instalasi). Terapkan parameter kernel berikut:

### Opsi A: Jika Menggunakan systemd-boot (Default CachyOS)
1. Buka konfigurasi kernel yang aktif di `/boot/loader/entries/`:
   ```bash
   sudo nano /boot/loader/entries/*cachyos*.conf
   ```
2. Pada baris `options`, tambahkan parameter berikut di bagian akhir:
   ```text
   nvme_core.default_ps_max_latency_us=0 pcie_aspm=off amd_iommu=on iommu=pt
   ```
3. *(Opsional - Jika masih mendapati freeze saat idle):* Tambahkan parameter pembatasan C-State:
   ```text
   processor.max_cstate=1
   ```
4. Simpan (`Ctrl + O`, `Enter`) dan keluar (`Ctrl + X`).

---

### Opsi B: Jika Menggunakan GRUB
1. Edit konfigurasi GRUB:
   ```bash
   sudo nano /etc/default/grub
   ```
2. Temukan baris `GRUB_CMDLINE_LINUX_DEFAULT` dan tambahkan parameter:
   ```bash
   GRUB_CMDLINE_LINUX_DEFAULT="quiet splash nvme_core.default_ps_max_latency_us=0 pcie_aspm=off amd_iommu=on iommu=pt"
   ```
3. Perbarui konfigurasi GRUB:
   ```bash
   sudo grub-mkconfig -o /boot/grub/grub.cfg
   ```

---

## 3. Konfigurasi GPU Switching (supergfxctl & ASUSctl)

Laptop ASUS TUF A15 FX506IU tidak memiliki physical MUX switch. Port HDMI eksternal dihubungkan langsung ke NVIDIA GTX 1660 Ti, sedangkan panel laptop bawaan dihubungkan ke AMD Radeon iGPU.

1. **Pastikan layanan `supergfxd` aktif:**
   ```bash
   sudo systemctl enable --now supergfxd
   ```
2. **Periksa status mode GPU aktif:**
   ```bash
   supergfxctl -g
   ```
3. **Gunakan Mode Hybrid (Sangat Disarankan):**
   ```bash
   supergfxctl -m Hybrid
   ```
   > Mode *Hybrid* memungkinkan sistem menggunakan AMD iGPU untuk desktop hemat daya, sambil mengizinkan GTX 1660 Ti menyala otomatis saat monitor HDMI ditancapkan atau saat aplikasi gaming dijalankan via `prime-run`.

---

## 4. Konfigurasi Udev Rule untuk Menolak Power Management NVMe (Opsional Tambahan)

Untuk memastikan Linux tidak pernah menidurkan kontroler Realtek NVMe melalui runtime PM:

Buat berkas aturan udev:
```bash
sudo nano /etc/udev/rules.d/99-nvme-power.rules
```
Isi dengan:
```udev
# Nonaktifkan runtime power management untuk Realtek NVMe RTS5772
ACTION=="add", SUBSYSTEM=="pci", ATTR{vendor}=="0x10ec", ATTR{device}=="0x5772", ATTR{power/control}="on"
```

---

## 5. Perintah Diagnostik & Monitoring Log di Linux

Jika sistem mengalami restart atau pembekuan, jalankan perintah ini segera setelah reboot untuk memeriksa titik kegagalan:

1. **Melihat Log Booting Sebelumnya (Crash Log):**
   ```bash
   journalctl -b -1 -k --grep="MCE|AER|nvme|amdgpu|nouveau|NVRM"
   ```
2. **Memverifikasi Parameter NVMe APST Telah Aktif di Kernel:**
   ```bash
   cat /sys/module/nvme_core/parameters/default_ps_max_latency_us
   # Harus menghasilkan output: 0
   ```
3. **Memverifikasi Kebijakan PCIe ASPM:**
   ```bash
   cat /sys/module/pcie_aspm/parameters/policy
   # Harus menampilkan: [performance] atau 'off'
   ```
4. **Memeriksa Status Hardware Machine Check (MCE):**
   ```bash
   sudo mcelog --dmi
   # Atau jika menggunakan rasdaemon:
   sudo ras-mc-ctl --error-count
   ```
