# Prototyping Pengendali Motor Stepper Multi-Mode Berbasis Finite State Machine (FSM) untuk Aktuasi Presisi dengan PDK Sky130

Repositori ini berisi rancangan, verifikasi, *prototyping* FPGA, hingga sintesis ASIC (*RTL-to-GDSII*) untuk Tugas Besar mata kuliah **Aplikasi Sistem Digital (Apsisdig)**.

## Deskripsi Singkat
Modul inti (`src/stepper_core.sv`) merupakan *digital core* pengendali motor stepper 4-fasa berbasis Moore FSM (9 *state*: `IDLE` dan `S0`–`S7`) yang dirancang *portable* untuk target FPGA maupun ASIC (PDK Sky130).

**Fitur Utama:**
- **3 Mode Operasi (`mode[1:0]`):** Wave Drive (`00`), Full-Step (`01`), dan Half-Step (`10`/`11`).
- **Kontrol Arah (`dir`):** Searah jarum jam (`0` / CW) dan berlawanan arah jarum jam (`1` / CCW).
- **4 Level Kecepatan (`speed_sel[1:0]`):** Menggunakan *clock prescaler* 24-bit.
- **Indikator Status (`busy`):** Aktif tinggi (`1`) saat motor beroperasi dan `0` saat `IDLE`.

---

## Pembagian Tugas Kelompok

| Anggota | Peran | Folder Kerja | Status & Fokus Tugas |
| :--- | :--- | :--- | :--- |
| **Yuhsinu Syahbani Putra** (`@yuhsinu454`) | RTL & FPGA Lead | `src/`, `fpga/` | Tahap 1 (RTL & simulasi) selesai. Lanjut Tahap 2 (*wrapper* FPGA, demo, *resource* & *Fmax*). |
| **[Nama Anggota 2]** (`@username2`) | Physical Designer | `librelane/` | Tahap 3: Konfigurasi & eksekusi LibreLane (PDK Sky130), verifikasi 0 DRC/LVS, *layout* KLayout, dan analisis log PPA. |
| **[Nama Anggota 3]** (`@username3`) | Verification & Docs Lead | `tb/`, `docs/` | Tahap 4: Memahami verifikasi *golden model*/*testbench*, melengkapi diagram blok & FSM, menyusun laporan akhir (Bab I–VII), dan tabel komparasi FPGA vs. ASIC. |

---

## Struktur Repositori

```text
Tubes-Apsisdig-stepper/
├── src/         # Kode RTL portable utama (stepper_core.sv) - JANGAN DIUBAH tanpa kesepakatan tim
├── tb/          # Golden model Python, test vectors, self-checking testbench, dan waveform (.vcd)
├── fpga/        # Top-level wrapper, pin constraints, dan laporan sintesis FPGA
├── librelane/   # Konfigurasi config.json/yaml, hasil layout GDSII, dan laporan sintesis ASIC
└── docs/        # Diagram arsitektur, screenshot bukti verifikasi, slide presentasi, dan laporan
```

---

## Cara Menjalankan Verifikasi Tahap 1 (Ubuntu / WSL)

Pastikan `iverilog`, `verilator`, `gtkwave`, dan `python3` sudah terpasang, lalu jalankan perintah berikut dari folder utama proyek:

```bash
# 1. Cek aturan penulisan & bebas latch (Verilator Lint)
verilator --lint-only -Wall src/stepper_core.sv

# 2. Generate 115 vektor uji dari Golden Model Python
python3 tb/golden_model.py

# 3. Kompilasi dan jalankan self-checking testbench
iverilog -g2012 -o tb/sim.out src/stepper_core.sv tb/tb_stepper_core.sv
vvp tb/sim.out

# 4. Buka grafik gelombang hasil simulasi
gtkwave tb/stepper_core.vcd &
```

Hasil verifikasi saat ini: **115/115 vektor PASS (0 gagal, cakupan 9/9 state FSM)**.

---

## Aturan Kolaborasi Git untuk Tim

Agar pekerjaan tidak saling menimpa (*merge conflict*), ikuti alur berikut:

1. **Clone repositori (cukup sekali):**
   ```bash
   git clone [https://github.com/yuhsinu454/tubes-apsisdig-stepper.git](https://github.com/yuhsinu454/tubes-apsisdig-stepper.git)
   cd tubes-apsisdig-stepper
   ```
2. **Buat *branch* sesuai tugas masing-masing sebelum mulai mengedit:**
   - Tahap 2 (FPGA): `git checkout -b tahap2-fpga`
   - Tahap 3 (LibreLane): `git checkout -b tahap3-librelane`
   - Tahap 4 (Dokumentasi): `git checkout -b tahap4-docs`
3. **Aturan File Inti:** Dilarang mengubah isi `src/stepper_core.sv` tanpa izin grup karena file ini dipakai bersama oleh simulasi, FPGA, dan LibreLane.
4. **Upload progres ke *branch* masing-masing:**
   ```bash
   git add .
   git commit -m "deskripsikan progres singkat di sini"
   git push -u origin nama-branch-kamu
   ```
5. Buka halaman repositori di GitHub lalu buat **Pull Request** ke `main` agar seluruh anggota bisa meninjau dan menggabungkan (*merge*) hasilnya dengan rapi.