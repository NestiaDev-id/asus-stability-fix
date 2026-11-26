@echo off
setlocal enabledelayedexpansion
title Kembalikan Nilai Default - ASUS TUF FX506IU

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
echo    MENGEMBALIKAN PENGATURAN DAYA KE NILAI STANDAR PABRIK WINDOWS
echo ======================================================================
echo.

:: 1. Processor: IDLEDISABLE -> 0 (Enable Idle)
echo [1/8] Mengembalikan Processor Idle ke status aktif (IDLEDISABLE = 0)...
powercfg /setacvalueindex SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 5d76a2ca-e8c0-402f-a133-2158492d58ad 0
powercfg /setdcvalueindex SCHEME_CURRENT 54533251-82be-4824-96c1-47b60b740d00 5d76a2ca-e8c0-402f-a133-2158492d58ad 0

:: 2. PCIe ASPM: AC -> 0 (Off), DC -> 2 (Maximum Power Savings)
echo [2/8] Mengembalikan PCIe ASPM (AC: 0 / Off, DC: 2 / Max Savings)...
powercfg /setacvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 0
powercfg /setdcvalueindex SCHEME_CURRENT 501a4d13-42af-4429-9fd1-a8218c268e20 ee12f906-d277-404b-b6da-e5fa1a576df5 2

:: 3. NVMe Primary & Secondary Idle Timeout -> Default (200ms / 2000ms)
echo [3/8] Mengembalikan NVMe Idle Timeout (Primary: 200ms, Sec: 2000ms)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 200
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d639518a-e56d-4345-8af2-b9f32fb26109 200
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d3d55efd-c1ff-424e-9dc3-441be7833010 2000
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 d3d55efd-c1ff-424e-9dc3-441be7833010 2000

:: 4. NVMe Transition Latency Tolerance -> Default (AC: 0ms, DC: 10ms)
echo [4/8] Mengembalikan Toleransi Latensi Transisi NVMe (AC: 0ms, DC: 10ms)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc95af4d-40e7-4b6d-835a-56d131dbc80e 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc95af4d-40e7-4b6d-835a-56d131dbc80e 10
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 dbc9e238-6de9-49e3-92cd-8c2b4946b472 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 dbc9e238-6de9-49e3-92cd-8c2b4946b472 0

:: 5. NVMe NOPPME -> Default (AC: 1 / On, DC: 0 / Off)
echo [5/8] Mengembalikan NVMe Permissive Mode (AC: 1, DC: 0)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc7372b6-ab2d-43ee-8797-15e9841f2cca 1
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 fc7372b6-ab2d-43ee-8797-15e9841f2cca 0

:: 6. DISKIDLE -> Default (1200 detik / 20 menit)
echo [6/8] Mengembalikan Turn Off Hard Disk After ke 1200 detik...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 6738e2c4-e8a5-4a42-b16a-e040e769756e 1200
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 6738e2c4-e8a5-4a42-b16a-e040e769756e 1200

:: 7. AHCI Link Power Management -> Default (AC: 0 / Active, DC: 1 / HIPM)
echo [7/8] Mengembalikan AHCI Link Power Management (AC: 0, DC: 1)...
powercfg /setacvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 0b2d69d7-a2a1-449c-9680-f91c70521c60 0
powercfg /setdcvalueindex SCHEME_CURRENT 0012ee47-9041-4b5d-9b77-535fba8b1442 0b2d69d7-a2a1-449c-9680-f91c70521c60 1

:: 8. Re-Aktivasi Skema Daya Aktif
echo [8/8] Mengaktifkan kembali skema daya...
powercfg /setactive SCHEME_CURRENT

echo.
echo ======================================================================
echo    PENGATURAN DAYA TELAH BERHASIL DIKEMBALIKAN KE DEFAULT!
echo ======================================================================
echo.
pause
