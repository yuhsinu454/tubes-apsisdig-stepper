`timescale 1ns/1ps

module tb_stepper_core;
    logic       clk;
    logic       rst_n;
    logic       en;
    logic       dir;
    logic [1:0] mode;
    logic [1:0] speed_sel;
    logic [3:0] coil_out;
    logic       busy;

    // Instansiasi DUT dengan pembagi clock kecil agar simulasi cepat
    stepper_core #(
        .DIV_0(24'd4),
        .DIV_1(24'd3),
        .DIV_2(24'd2),
        .DIV_3(24'd1)
    ) dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .en       (en),
        .dir      (dir),
        .mode     (mode),
        .speed_sel(speed_sel),
        .coil_out (coil_out),
        .busy     (busy)
    );

    // Clock 50 MHz (periode 20 ns)
    initial clk = 1'b0;
    always #10 clk = ~clk;

    integer     fd, status;
    integer     total_tests, fail_count;
    logic       v_rst_n, v_en, v_dir, exp_busy;
    logic [1:0] v_mode, v_speed_sel;
    logic [3:0] exp_coil;

    initial begin
        // Simpan waveform ke file .vcd untuk bukti GTKWave
        $dumpfile("tb/stepper_core.vcd");
        $dumpvars(0, tb_stepper_core);

        rst_n       = 1'b0;
        en          = 1'b0;
        dir         = 1'b0;
        mode        = 2'b00;
        speed_sel   = 2'b00;
        total_tests = 0;
        fail_count  = 0;

        fd = $fopen("tb/test_vectors.txt", "r");
        if (fd == 0) begin
            $display("[ERROR] File tb/test_vectors.txt tidak ditemukan! Jalankan python3 tb/golden_model.py dulu.");
            $finish;
        end

        while (!$feof(fd)) begin
            status = $fscanf(fd, "%b %b %b %b %b %b %b\n",
                             v_rst_n, v_en, v_dir, v_mode, v_speed_sel, exp_coil, exp_busy);
            if (status == 7) begin
                @(negedge clk);
                rst_n     = v_rst_n;
                en        = v_en;
                dir       = v_dir;
                mode      = v_mode;
                speed_sel = v_speed_sel;

                @(posedge clk);
                #1;
                total_tests = total_tests + 1;

                if (coil_out !== exp_coil || busy !== exp_busy) begin
                    $display("[FAIL] Cycle %0d | in(rst=%b en=%b dir=%b mode=%b spd=%b) | got(coil=%b busy=%b) != exp(coil=%b busy=%b)",
                             total_tests, rst_n, en, dir, mode, speed_sel, coil_out, busy, exp_coil, exp_busy);
                    fail_count = fail_count + 1;
                end
            end
        end

        $fclose(fd);
        $display("========================================================");
        $display("Total Vektor Diuji : %0d", total_tests);
        $display("Total Gagal        : %0d", fail_count);
        if (fail_count == 0)
            $display("STATUS VERIFIKASI  : PASS (100%% cocok dengan Golden Model)");
        else
            $display("STATUS VERIFIKASI  : FAIL");
        $display("========================================================");
        $finish;
    end
endmodule