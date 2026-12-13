# Prototyping Pengendali Motor Stepper Multi-Mode Berbasis Finite State Machine (FSM) untuk Aktuasi Presisi

Repositori proyek Tugas Besar **Aplikasi Sistem Digital (Apsisdig)** yang mencakup perancangan RTL (*Register Transfer Level*), verifikasi fungsional dengan *golden model*, *prototyping* FPGA (DE1-SoC / Cyclone V), hingga sintesis fisik ASIC (*RTL-to-GDSII*) menggunakan **LibreLane** dengan **PDK SkyWater 130 nm (`sky130A`)**.

---

## Status Proyek

- [x] **Tahap 1:** Perancangan RTL (`stepper_core.sv`) & Verifikasi Fungsional (115/115 *test vector* PASS)
- [x] **Tahap 2:** *Prototyping* FPGA menggunakan DESim & Sintesis Quartus Prime Lite (Cyclone V DE1-SoC)
- [x] **Tahap 3:** Sintesis ASIC *RTL-to-GDSII* menggunakan LibreLane 3.0.17 & PDK `sky130A` (DRC, LVS, Antenna Passed)
- [ ] **Tahap 4:** Penyusunan Laporan Akhir (Bab I–VII) & Slide Presentasi

---

## Fitur Utama (`stepper_core.sv`)

- **3 Mode Eksitasi 4-Fasa:** Wave Drive (`00`), Full-Step (`01`), dan Half-Step (`10` / `11`).
- **Kontrol Arah:** *Clockwise* (`dir = 0`) dan *Counter-Clockwise* (`dir = 1`).
- **4 Level Kecepatan:** Pembagi *clock* terparametrisasi (`speed_sel[1:0]`) dengan dukungan makro `` `ifdef SYNTHESIS `` agar simulasi cepat di DESim dan akurat 50 MHz pada sintesis perangkat keras.
- **Indikator Status:** Sinyal `busy` aktif saat motor berjalan (`en = 1`) dan reset aktif-rendah (`rst_n`).

---

## Ringkasan Hasil Komparasi: FPGA vs. ASIC

| Parameter | Implementasi FPGA (Tahap 2) | Implementasi ASIC (Tahap 3) |
| :--- | :--- | :--- |
| **Target / Teknologi** | Intel Cyclone V `5CSEMA5F31C6` (DE1-SoC, 28 nm) | SkyWater PDK `sky130A` (130 nm) |
| **Tool Alur Desain** | Quartus Prime Lite 20.1.1 + DESim / ModelSim | LibreLane 3.0.17 (Yosys, OpenROAD, Magic, Netgen, KLayout) |
| **Luas / Resource** | 36 / 32.070 ALMs (< 1%), 33 Registers, 25 Pins | 302 Standard Cells; Stdcell Area: 2.678,82 µm² (Utilisasi 61,52%) |
| **Dimensi Chip (Area)** | Chip FPGA tetap (0 BRAM, 0 DSP, 0 PLL) | Core Area: 4.354,18 µm²; Die Area: **6.883,53 µm²** (~0,0069 mm²) |
| **Target Clock** | 50 MHz (T = 20 ns) | 50 MHz (T = 20 ns) |
| **Fmax (Worst Corner)** | **203,96 MHz** (Slow 1100mV 85°C) | **84,85 MHz** (Worst PVT Corner) |
| **Fmax (Typical Corner)** | — | **123,49 MHz** (`nom_tt_025C_1v80`) |
| **Setup & Hold Slack** | Timing Met (margin luas pada 50 MHz) | Setup WS: +8,21 ns (Worst) / +11,90 ns (Nom); Hold WS: +0,12 ns (Worst) |
| **Konsumsi Daya (Power)** | Daya statis board FPGA lebih tinggi | **0,278 mW** (Internal: 175,66 µW, Switching: 102,36 µW, Leakage: 4,55 nW) |
| **Verifikasi / Signoff** | 0 Errors (Analysis, Fitter, Timing Analyzer) | **0 DRC** (Magic & KLayout), **0 LVS**, **0 Antenna Violation** |

---

## Struktur Direktori

```text
tubes-apsisdig-stepper/
├── src/
│   └── stepper_core.sv                  # Modul inti RTL FSM pengendali motor stepper
├── tb/
│   ├── golden_model.py                  # Golden model Python & generator 115 test vector
│   ├── tb_stepper_core.sv               # Self-checking testbench SystemVerilog
│   └── test_vectors.txt                 # Vektor uji hasil generasi golden model
├── fpga/
│   ├── desim_stepper/                   # Wrapper top.sv & skrip simulasi DESim
│   └── quartus_stepper/                 # Proyek Quartus Prime Lite & stepper.sdc (50 MHz)
├── librelane/
│   ├── config.yaml                      # Konfigurasi LibreLane (Sky130, Slang, 50 MHz)
│   └── results/
│       ├── stepper_core.gds             # Layout fisik final ASIC (GDSII)
│       └── metrics.json                 # Laporan metrik PPA, timing, dan signoff
└── docs/                                # Bukti waveform, demo DESim, Quartus, & KLayout
```

---

## Dokumentasi & Bukti Hasil

### 1. Verifikasi RTL (GTKWave — 115/115 PASS)
![GTKWave Simulation](docs/GTKWave.png)

### 2. Prototyping FPGA (DESim & Quartus Prime Lite)
- **Video Demo Pergeseran LED DESim:** [`docs/2026-12-13 09-03-40.mp4`](docs/2026-12-13%2009-03-40.mp4)

![Quartus Resource Utilization](docs/Resource%20Utilization.png)
![Quartus Fmax Summary](docs/Fmax.png)

### 3. Sintesis ASIC (LibreLane PDK Sky130 & KLayout)
![LibreLane Signoff Passed](docs/Eksekusi%20alur%20penuh%20RTL-to-GDSII.png)
![KLayout GDSII stepper_core](docs/Klayout%20stepper_core%20gds.png)

---

## Cara Menjalankan Ulang

### 1. Simulasi RTL (Icarus Verilog + Python)
```bash
python3 tb/golden_model.py
iverilog -g2012 -o tb/sim.out src/stepper_core.sv tb/tb_stepper_core.sv
vvp tb/sim.out
```

### 2. Demo FPGA Virtual (DESim)
1. Buka aplikasi **DESim**, klik **Open Project**, lalu pilih folder `fpga/desim_stepper/`.
2. Klik **Compile Testbench** -> **Start Simulation**.
3. Pastikan `KEY[0]` aktif (reset tidak ditekan), nyalakan `SW[0]` (`en`), lalu atur `SW[1]` (`dir`), `SW[3:2]` (`mode`), dan `SW[5:4]` (`speed_sel`) untuk mengamati pola koil pada `LEDR[3:0]` dan indikator `busy` pada `LEDR[9]`.

### 3. Sintesis ASIC (LibreLane Dockerized — WSL2 / Linux)
```bash
librelane --dockerized --run-tag run_stepper librelane/config.yaml
librelane --dockerized --last-run --flow OpenInKLayout librelane/config.yaml
```

---

## Pembagian Tugas Tim

| Anggota | Peran & Tanggung Jawab |
| :--- | :--- |
| **Yuhsinu Syahbani Putra** (`@yuhsinu454`) | Tahap 1 (RTL & Verifikasi), Tahap 2 (FPGA DESim & Quartus), Tahap 3 (ASIC LibreLane Sky130), Manajemen Repositori |
| **[Nama Anggota 2]** | Tahap 4 (Penyusunan Laporan Akhir & Slide Presentasi) |
| **[Nama Anggota 3]** | Tahap 4 (Penyusunan Laporan Akhir & Slide Presentasi) |
