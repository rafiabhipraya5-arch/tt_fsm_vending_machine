`timescale 1ns/1ps

module tb_fsm_vending;
    localparam integer DATA_W = 8;

    reg               clk;
    reg               rst_n;
    reg               any_key;
    reg               enter;
    reg               back;
    reg               cancel;
    reg               kode_valid;
    reg  [3:0]        kode_in;
    reg  [DATA_W-1:0] qty_in;
    reg  [DATA_W-1:0] harga_satuan;
    reg  [DATA_W-1:0] uang_in;
    reg               kembalian_done;
    reg               motor_done;

    wire [2:0]        state;
    wire [8*24-1:0]   state_name;
    wire [3:0]        kode_barang;
    wire [DATA_W-1:0] qty;
    wire [DATA_W-1:0] total_harga;
    wire [DATA_W-1:0] uang;
    wire [DATA_W-1:0] kembalian;
    wire              start_kembalian;
    wire              start_motor;

    fsm_vending #(.DATA_W(DATA_W)) dut (
        .clk(clk),
        .rst_n(rst_n),
        .any_key(any_key),
        .enter(enter),
        .back(back),
        .cancel(cancel),
        .kode_valid(kode_valid),
        .kode_in(kode_in),
        .qty_in(qty_in),
        .harga_satuan(harga_satuan),
        .uang_in(uang_in),
        .kembalian_done(kembalian_done),
        .motor_done(motor_done),
        .state(state),
        .state_name(state_name),
        .kode_barang(kode_barang),
        .qty(qty),
        .total_harga(total_harga),
        .uang(uang),
        .kembalian(kembalian),
        .start_kembalian(start_kembalian),
        .start_motor(start_motor)
    );

    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    initial begin
        $dumpfile("tb_fsm_vending.vcd");
        $dumpvars(0, tb_fsm_vending);

        $monitor("t=%0t | state=%0d (%0s) | enter=%b back=%b cancel=%b | total=%0d uang=%0d kemb=%0d",
                 $time, state, state_name, enter, back, cancel, total_harga, uang, kembalian);

        // 0. RESET -> S0_IDLE (0)
        rst_n          = 1'b0;
        any_key        = 1'b0;
        enter          = 1'b0;
        back           = 1'b0;
        cancel         = 1'b0;
        kode_valid     = 1'b0;
        kode_in        = 4'd0;
        qty_in         = 8'd0;
        harga_satuan   = 8'd0;
        uang_in        = 8'd0;
        kembalian_done = 1'b0;
        motor_done     = 1'b0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1;
        repeat (2) @(posedge clk);

        // 1. S0 (0) -> S1 (1) via any_key, lalu BACK tetap di S1 (1)
        any_key = 1'b1;
        repeat (2) @(posedge clk);
        any_key = 1'b0;
        repeat (2) @(posedge clk);

        back = 1'b1;
        repeat (2) @(posedge clk);
        back = 1'b0;
        repeat (2) @(posedge clk);

        // 2. S1 (1) -> S2 (2) via ENTER & kode_valid, lalu BACK -> kembali ke S1 (1)
        kode_in    = 4'd1;
        kode_valid = 1'b1;
        enter      = 1'b1;
        repeat (2) @(posedge clk);
        kode_valid = 1'b0;
        enter      = 1'b0;
        repeat (2) @(posedge clk);

        back = 1'b1;
        repeat (2) @(posedge clk);
        back = 1'b0;
        repeat (2) @(posedge clk);

        // 3. S1 (1) -> S2 (2), lalu CANCEL di S2 -> kembali ke S0 (0)
        kode_in    = 4'd1;
        kode_valid = 1'b1;
        enter      = 1'b1;
        repeat (2) @(posedge clk);
        kode_valid = 1'b0;
        enter      = 1'b0;
        repeat (2) @(posedge clk);

        cancel = 1'b1;
        repeat (2) @(posedge clk);
        cancel = 1'b0;
        repeat (2) @(posedge clk);

        // 4. S0 (0) -> S1 (1) -> S2 (2) -> S3 (3) -> S4 (4) dengan uang kurang (10 < 20) -> balik ke S3 (3)
        any_key = 1'b1;
        repeat (2) @(posedge clk);
        any_key = 1'b0;
        repeat (2) @(posedge clk);

        kode_in = 4'd1; kode_valid = 1'b1; enter = 1'b1;
        repeat (2) @(posedge clk);
        kode_valid = 1'b0; enter = 1'b0;
        repeat (2) @(posedge clk);

        qty_in = 8'd2; harga_satuan = 8'd10; enter = 1'b1; // total_harga = 20
        repeat (2) @(posedge clk);
        enter = 1'b0;
        repeat (2) @(posedge clk);

        uang_in = 8'd10; enter = 1'b1; // kurang dari 20 -> S4 lalu balik ke S3
        repeat (2) @(posedge clk);
        enter = 1'b0;
        repeat (3) @(posedge clk);

        // 5. CANCEL saat di S3 (3) -> kembali ke S0 (0)
        cancel = 1'b1;
        repeat (2) @(posedge clk);
        cancel = 1'b0;
        repeat (2) @(posedge clk);

        // 6. Jalur sukses penuh: S0 (0) -> S1 (1) -> S2 (2) -> S3 (3) -> S4 (4) -> S5 (5) -> S6 (6) -> S0 (0)
        any_key = 1'b1;
        repeat (2) @(posedge clk);
        any_key = 1'b0;
        repeat (2) @(posedge clk);

        kode_in = 4'd1; kode_valid = 1'b1; enter = 1'b1;
        repeat (2) @(posedge clk);
        kode_valid = 1'b0; enter = 1'b0;
        repeat (2) @(posedge clk);

        qty_in = 8'd2; harga_satuan = 8'd10; enter = 1'b1; // total_harga = 20
        repeat (2) @(posedge clk);
        enter = 1'b0;
        repeat (2) @(posedge clk);

        uang_in = 8'd30; enter = 1'b1; // 30 >= 20 -> S4 -> S5 (kembalian = 10)
        repeat (2) @(posedge clk);
        enter = 1'b0;
        repeat (3) @(posedge clk);

        kembalian_done = 1'b1; // S5 -> S6
        repeat (2) @(posedge clk);
        kembalian_done = 1'b0;
        repeat (3) @(posedge clk);

        motor_done = 1'b1; // S6 -> S0
        repeat (2) @(posedge clk);
        motor_done = 1'b0;
        repeat (3) @(posedge clk);

        $finish;
    end
endmodule
