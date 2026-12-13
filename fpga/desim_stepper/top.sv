// Copyright (c) 2020 FPGAcademy
// Please see license at https://github.com/fpgacademy/DESim

// Protect against undefined nets
`default_nettype none

module top (CLOCK_50, KEY, SW, LEDR);
    input  logic       CLOCK_50; // DE-series 50 MHz clock signal
    input  logic [3:0] KEY;      // DE-series pushbuttons
    input  logic [9:0] SW;       // DE-series switches
    output logic [9:0] LEDR;     // DE-series LEDs

    // Pembagi kecil saat simulasi DESim agar pergeseran LED terlihat jelas,
    // dan pembagi 50 MHz asli saat disintesis di Quartus.
    `ifdef SYNTHESIS
        localparam [23:0] P_DIV_0 = 24'd12_500_000;
        localparam [23:0] P_DIV_1 = 24'd6_250_000;
        localparam [23:0] P_DIV_2 = 24'd3_125_000;
        localparam [23:0] P_DIV_3 = 24'd1_562_500;
    `else
        localparam [23:0] P_DIV_0 = 24'd128_000;
        localparam [23:0] P_DIV_1 = 24'd64_000;
        localparam [23:0] P_DIV_2 = 24'd32_000;
        localparam [23:0] P_DIV_3 = 24'd16_000;
    `endif

    logic [3:0] coil_w;
    logic       busy_w;

    stepper_core #(
        .DIV_0(P_DIV_0),
        .DIV_1(P_DIV_1),
        .DIV_2(P_DIV_2),
        .DIV_3(P_DIV_3)
    ) u_stepper (
        .clk      (CLOCK_50),
        .rst_n    (KEY[0]),   // Push Button 0 (tercentang = 1/jalan, lepas = 0/reset)
        .en       (SW[0]),    // Switch 0: ON/OFF motor
        .dir      (SW[1]),    // Switch 1: 0 = CW, 1 = CCW
        .mode     (SW[3:2]),  // Switch 3..2: 00 Wave, 01 Full-Step, 10/11 Half-Step
        .speed_sel(SW[5:4]),  // Switch 5..4: 4 level kecepatan
        .coil_out (coil_w),
        .busy     (busy_w)
    );

    assign LEDR[3:0] = coil_w;   // 4 LED kanan = 4 koil motor stepper (A, B, C, D)
    assign LEDR[8:4] = 5'b00000; // Matikan LED tengah yang tidak dipakai
    assign LEDR[9]   = busy_w;   // LED paling kiri = indikator status aktif (busy)

endmodule

`default_nettype wire