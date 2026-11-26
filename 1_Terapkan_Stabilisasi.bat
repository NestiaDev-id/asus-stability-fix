@echo off
setlocal enabledelayedexpansion
title Penerapan Stabilisasi Daya - ASUS TUF FX506IU

:: ======================================================================
:: Cek Hak Akses Administrator
:: ======================================================================
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo.
    echo [ERROR] Skrip ini HARUS dijalankan sebagai Administrator!
    echo Silakan klik kanan file ini dan pilih 'Run as administrator'.
    echo.
    pause
    exit /b 1
)

echo ======================================================================
echo    MEMULAI PENERAPAN STABILISASI DAYA (ASUS TUF A15 FX506IU)
echo    Target: IDLEDISABLE + PCIe ASPM Off + NVMe APST/NOPPME Disabled
echo ======================================================================
echo.

:: 1. Subgroup Processor: IDLEDISABLE (Processor Idle Disable)
echo [1/8] Mengatur Processor Idle Disable (IDLEDISABLE = 1)...
powercfg /setacvalueindex SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 5d76a2ca-e8c0-402f-a133-2158492d58ad 1
powercfg /setdcvalueindex SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 5d76a2ca-e8c0-402f-a133-2158492d58ad 1

:: 2. Subgroup PCI Express: Link State Power Management (ASPM) -> Off (0)
echo [2/8] Mengatur PCIe ASPM ke Off (AC: 0, DC: 0)...
powercfg /setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
powercfg /setdcvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0

:: 3. Subgroup Disk: Primary & Secondary NVMe Idle Timeout -> 0 (Disabled)
echo [3/8] Menonaktifkan NVMe Primary & Secondary Idle Timeout (0 ms)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 0
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d3d55efd-c1ff-424e-9dc3-441be7833010 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d3d55efd-c1ff-424e-9dc3-441be7833010 0

:: 4. Subgroup Disk: Primary & Secondary NVMe Latency Tolerance -> 0 (Disabled)
echo [4/8] Mengunci Toleransi Latensi Transisi NVMe ke 0 ms...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc95af4d-40e7-4b6d-835a-56d131dbc80e 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc95af4d-40e7-4b6d-835a-56d131dbc80e 0
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 dbc9e238-6de9-49e3-92cd-8c2b4946b472 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 dbc9e238-6de9-49e3-92cd-8c2b4946b472 0

:: 5. Subgroup Disk: NVMe NOPPME -> 0 (Off)
echo [5/8] Mematikan NVMe Non-Operational Permissive Mode (NOPPME = Off)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc7372b6-ab2d-43ee-8797-15e9841f2cca 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc7372b6-ab2d-43ee-8797-15e9841f2cca 0

:: 6. Subgroup Disk: DISKIDLE (Turn off hard disk after) -> 0 (Never)
echo [6/8] Menonaktifkan Spindown Hard Disk / SSD (DISKIDLE = 0 detik)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 6738e2c4-e8a5-4a42-b16a-e040e769756e 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 6738e2c4-e8a5-4a42-b16a-e040e769756e 0

:: 7. Subgroup Disk: AHCI Link Power Management -> Active (0)
echo [7/8] Mengatur AHCI Link Power Management ke Active (0)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 0b2d69d7-a2a1-449c-9680-f91c70521c60 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 0b2d69d7-a2a1-449c-9680-f91c70521c60 0

:: 8. Re-Aktivasi Skema Daya Aktif
echo [8/8] Mengaktifkan kembali skema daya...
powercfg /setactive SCHEME_CURRENT

echo.
echo ======================================================================
echo    SELURUH PARAMETER STABILISASI TELAH BERHASIL DITERAPKAN!
echo ======================================================================
echo.
pause
