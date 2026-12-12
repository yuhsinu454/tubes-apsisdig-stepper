# ============================================================================
# Golden Model untuk stepper_core.sv
# Menghasilkan file tb/test_vectors.txt berisi (input + expected output)
# Format per baris: rst_n en dir mode speed_sel exp_coil exp_busy
# ============================================================================

IDLE = -1
DIVS = {0: 4, 1: 3, 2: 2, 3: 1}  # Disamakan dengan parameter testbench

COIL_TABLE = {
    IDLE: 0b0000,
    0:    0b1000,  # S0
    1:    0b1100,  # S1
    2:    0b0100,  # S2
    3:    0b0110,  # S3
    4:    0b0010,  # S4
    5:    0b0011,  # S5
    6:    0b0001,  # S6
    7:    0b1001,  # S7
}


class StepperGoldenModel:
    def __init__(self):
        self.state = IDLE
        self.cnt = 0

    def _next_state(self, en, direction, mode, step_tick):
        if en == 0:
            return IDLE
        if self.state == IDLE:
            return 1 if mode == 1 else 0
        if not step_tick:
            return self.state

        s = self.state
        if mode == 0:  # Wave Drive (genap: S0, S2, S4, S6)
            step = 2 if (s % 2 == 0) else 1
        elif mode == 1:  # Full-Step (ganjil: S1, S3, S5, S7)
            step = 2 if (s % 2 == 1) else 1
        else:  # Half-Step (semua state S0..S7)
            step = 1

        return (s - step) % 8 if direction == 1 else (s + step) % 8

    def step_cycle(self, rst_n, en, direction, mode, speed_sel):
        if rst_n == 0:
            self.state = IDLE
            self.cnt = 0
        else:
            target_div = DIVS[speed_sel]
            step_tick = (en == 1) and (self.state != IDLE) and (self.cnt >= target_div - 1)
            nxt_state = self._next_state(en, direction, mode, step_tick)
            nxt_cnt = 0 if (en == 0 or self.state == IDLE or step_tick) else (self.cnt + 1)
            self.state = nxt_state
            self.cnt = nxt_cnt

        coil_out = COIL_TABLE[self.state]
        busy = 0 if self.state == IDLE else 1
        return coil_out, busy


def generate_vectors(output_path="tb/test_vectors.txt"):
    model = StepperGoldenModel()
    vectors = []
    visited_states = set()

    def run(cycles, rst_n, en, direction, mode, speed_sel):
        for _ in range(cycles):
            exp_coil, exp_busy = model.step_cycle(rst_n, en, direction, mode, speed_sel)
            visited_states.add(model.state)
            vectors.append(
                f"{rst_n:01b} {en:01b} {direction:01b} {mode:02b} "
                f"{speed_sel:02b} {exp_coil:04b} {exp_busy:01b}"
            )

    # 1. Reset awal & kondisi IDLE
    run(3,  rst_n=0, en=0, direction=0, mode=0, speed_sel=3)
    run(3,  rst_n=1, en=0, direction=0, mode=0, speed_sel=3)

    # 2. Mode 00 (Wave Drive): CW lalu CCW (speed tercepat DIV_3=1)
    run(8,  rst_n=1, en=1, direction=0, mode=0, speed_sel=3)
    run(8,  rst_n=1, en=1, direction=1, mode=0, speed_sel=3)

    # 3. Kembali ke IDLE
    run(2,  rst_n=1, en=0, direction=0, mode=1, speed_sel=3)

    # 4. Mode 01 (Full-Step): CW lalu CCW (uji DIV_2=2)
    run(12, rst_n=1, en=1, direction=0, mode=1, speed_sel=2)
    run(12, rst_n=1, en=1, direction=1, mode=1, speed_sel=2)

    # 5. Mode 10 (Half-Step): CW penuh lalu CCW penuh (mencakup semua S0..S7)
    run(12, rst_n=1, en=1, direction=0, mode=2, speed_sel=3)
    run(12, rst_n=1, en=1, direction=1, mode=2, speed_sel=3)

    # 6. Uji perpindahan mode langsung saat berjalan & speed lambat (DIV_1=3, DIV_0=4)
    run(10, rst_n=1, en=1, direction=0, mode=3, speed_sel=1)
    run(16, rst_n=1, en=1, direction=1, mode=0, speed_sel=0)
    run(10, rst_n=1, en=1, direction=0, mode=1, speed_sel=3)

    # 7. Uji reset mendadak di tengah operasi
    run(3,  rst_n=0, en=1, direction=0, mode=2, speed_sel=3)
    run(4,  rst_n=1, en=1, direction=0, mode=2, speed_sel=3)

    with open(output_path, "w") as f:
        f.write("\n".join(vectors) + "\n")

    print(f"Berhasil membuat {len(vectors)} vektor uji di {output_path}")
    print(f"State FSM yang tercapai ({len(visited_states)}/9): {sorted(visited_states)}")


if __name__ == "__main__":
    generate_vectors()