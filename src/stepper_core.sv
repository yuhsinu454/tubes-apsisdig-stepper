// ============================================================================
// Module  : stepper_core
// Deskripsi: Digital Core Pengendali Motor Stepper Multi-Mode Berbasis FSM
//            Portable RTL untuk FPGA dan ASIC (LibreLane)
// Mode    : 2'b00 = Wave Drive (1 koil aktif)
//           2'b01 = Full-Step  (2 koil aktif, torsi tinggi)
//           2'b10 / 2'b11 = Half-Step (8 langkah presisi)
// ============================================================================

module stepper_core #(
    // Default pembagi clock untuk 50 MHz (bisa di-override di testbench agar simulasi cepat)
    parameter [23:0] DIV_0 = 24'd12_500_000, // Paling lambat (~4 step/detik)
    parameter [23:0] DIV_1 = 24'd6_250_000,  // Sedang-lambat (~8 step/detik)
    parameter [23:0] DIV_2 = 24'd3_125_000,  // Sedang-cepat  (~16 step/detik)
    parameter [23:0] DIV_3 = 24'd1_562_500   // Paling cepat  (~32 step/detik)
) (
    input  logic       clk,       // Clock utama
    input  logic       rst_n,     // Reset active-low (0 = reset)
    input  logic       en,        // Enable motor (1 = jalan, 0 = berhenti)
    input  logic       dir,       // Arah putar (0 = CW, 1 = CCW)
    input  logic [1:0] mode,      // Pilihan mode langkah
    input  logic [1:0] speed_sel, // Pilihan level kecepatan
    output logic [3:0] coil_out,  // Output 4 koil motor (A, B, C, D) / 4 LED
    output logic       busy       // Indikator motor aktif
);

    // ------------------------------------------------------------------------
    // 1. DEFINISI STATE FSM (Control Path) - 9 State dengan enum
    // ------------------------------------------------------------------------
    typedef enum logic [3:0] {
        IDLE = 4'd0,
        S0   = 4'd1, // 1000 (Coil A)
        S1   = 4'd2, // 1100 (Coil A+B)
        S2   = 4'd3, // 0100 (Coil B)
        S3   = 4'd4, // 0110 (Coil B+C)
        S4   = 4'd5, // 0010 (Coil C)
        S5   = 4'd6, // 0011 (Coil C+D)
        S6   = 4'd7, // 0001 (Coil D)
        S7   = 4'd8  // 1001 (Coil D+A)
    } state_t;

    state_t state, next_state;

    // ------------------------------------------------------------------------
    // 2. DATAPATH: Prescaler / Pembagi Kecepatan Step
    // ------------------------------------------------------------------------
    logic [23:0] cnt;
    logic [23:0] target_div;
    logic        step_tick;

    always_comb begin
        case (speed_sel)
            2'b00:   target_div = DIV_0;
            2'b01:   target_div = DIV_1;
            2'b10:   target_div = DIV_2;
            2'b11:   target_div = DIV_3;
            default: target_div = DIV_0;
        endcase
    end

    // Tick aktif selama 1 siklus clock saat hitungan mencapai batas kecepatan
    assign step_tick = en && (state != IDLE) && (cnt >= (target_div - 24'd1));

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            cnt <= 24'd0;
        end else if (!en || (state == IDLE) || step_tick) begin
            cnt <= 24'd0;
        end else begin
            cnt <= cnt + 24'd1;
        end
    end

    // ------------------------------------------------------------------------
    // 3. CONTROL PATH: Register State FSM (Sekuensial)
    // ------------------------------------------------------------------------
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end

    // ------------------------------------------------------------------------
    // 4. CONTROL PATH: Logika Transisi Next-State (Kombinasional)
    // ------------------------------------------------------------------------
    always_comb begin
        next_state = state; // Default tahan state agar bebas latch

        if (!en) begin
            next_state = IDLE;
        end else if (state == IDLE) begin
            // Mulai dari S1 kalau mode Full-Step, selain itu mulai dari S0
            if (mode == 2'b01) next_state = S1;
            else               next_state = S0;
        end else if (step_tick) begin
            case (state)
                S0: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S6; else next_state = S2;
                        2'b01:   if (dir) next_state = S7; else next_state = S1;
                        default: if (dir) next_state = S7; else next_state = S1;
                    endcase
                end
                S1: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S0; else next_state = S2;
                        2'b01:   if (dir) next_state = S7; else next_state = S3;
                        default: if (dir) next_state = S0; else next_state = S2;
                    endcase
                end
                S2: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S0; else next_state = S4;
                        2'b01:   if (dir) next_state = S1; else next_state = S3;
                        default: if (dir) next_state = S1; else next_state = S3;
                    endcase
                end
                S3: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S2; else next_state = S4;
                        2'b01:   if (dir) next_state = S1; else next_state = S5;
                        default: if (dir) next_state = S2; else next_state = S4;
                    endcase
                end
                S4: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S2; else next_state = S6;
                        2'b01:   if (dir) next_state = S3; else next_state = S5;
                        default: if (dir) next_state = S3; else next_state = S5;
                    endcase
                end
                S5: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S4; else next_state = S6;
                        2'b01:   if (dir) next_state = S3; else next_state = S7;
                        default: if (dir) next_state = S4; else next_state = S6;
                    endcase
                end
                S6: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S4; else next_state = S0;
                        2'b01:   if (dir) next_state = S5; else next_state = S7;
                        default: if (dir) next_state = S5; else next_state = S7;
                    endcase
                end
                S7: begin
                    case (mode)
                        2'b00:   if (dir) next_state = S6; else next_state = S0;
                        2'b01:   if (dir) next_state = S5; else next_state = S1;
                        default: if (dir) next_state = S6; else next_state = S0;
                    endcase
                end
                default: next_state = IDLE;
            endcase
        end
    end

    // ------------------------------------------------------------------------
    // 5. OUTPUT DECODER (Moore FSM: output murni bergantung pada state)
    // ------------------------------------------------------------------------
    always_comb begin
        coil_out = 4'b0000;
        busy     = 1'b0;

        case (state)
            IDLE: begin coil_out = 4'b0000; busy = 1'b0; end
            S0:   begin coil_out = 4'b1000; busy = 1'b1; end
            S1:   begin coil_out = 4'b1100; busy = 1'b1; end
            S2:   begin coil_out = 4'b0100; busy = 1'b1; end
            S3:   begin coil_out = 4'b0110; busy = 1'b1; end
            S4:   begin coil_out = 4'b0010; busy = 1'b1; end
            S5:   begin coil_out = 4'b0011; busy = 1'b1; end
            S6:   begin coil_out = 4'b0001; busy = 1'b1; end
            S7:   begin coil_out = 4'b1001; busy = 1'b1; end
            default: begin coil_out = 4'b0000; busy = 1'b0; end
        endcase
    end

endmodule
