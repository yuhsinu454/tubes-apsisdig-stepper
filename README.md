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
- **Indikator Status:** Sinyal `busy` aktif saat motor berjalan (`en = 1`) dan reset sinkron/asinkron aktif-rendah (`rst_n`).

---

## Ringkasan Hasil Komparasi: FPGA vs. ASIC

| Parameter | Implementasi FPGA (Tahap 2) | Implementasi ASIC (Tahap 3) |
| :--- | :--- | :--- |
| **Target / Teknologi** | Intel Cyclone V `5CSEMA5F31C6` (DE1-SoC, 28 nm) | SkyWater PDK `sky130A` (130 nm) |
| **Tool Alur Desain** | Quartus Prime Lite 20.1.1 + DESim / ModelSim | LibreLane 3.0.17 (Yosys, OpenROAD, Magic, Netgen, KLayout) |
| **Luas / Resource** | 36 / 32.070 ALMs (< 1%), 33 Registers, 25 Pins | 302 Standard Cells; Stdcell Area: 2.678,82 µm² (Utilisasi 61,52%) |
| **Dimensi Chip (Area)** | Chip FPGA tetap (0 BRAM, 0 DSP, 0 PLL) | Core Area: 4.354,18 µm²; Die Area: **6.883,53 µm²** (~0,0069 mm²) |
| **Target Clock** | 50 MHz ($T = 20\text{ ns}$) | 50 MHz ($T = 20\text{ ns}$) |
| **$F_{max}$ (Worst Corner)** | **203,96 MHz** (Slow 1100mV 85°C) | **84,85 MHz** (Worst PVT Corner) |
| **$F_{max}$ (Typical Corner)** | — | **123,49 MHz** (`nom_tt_025C_1v80`) |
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
