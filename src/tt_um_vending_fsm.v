`default_nettype none

module tt_um_vending_fsm (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

    localparam integer DATA_W = 8;

    wire              any_key        = ui_in[0];
    wire              enter          = ui_in[1];
    wire              back           = ui_in[2];
    wire              cancel         = ui_in[3];
    wire              kode_valid     = ui_in[4];
    wire              kembalian_done = ui_in[5];
    wire              motor_done     = ui_in[6];

    // Menggunakan uio_in untuk nilai data multi-bit saat integrasi penuh
    wire [3:0]        kode_in        = uio_in[3:0];
    wire [DATA_W-1:0] qty_in         = {4'd0, uio_in[7:4]};
    wire [DATA_W-1:0] harga_satuan   = 8'd10;
    wire [DATA_W-1:0] uang_in        = {ui_in[7], uio_in[6:0]};

    wire [2:0]        state;
    wire [8*24-1:0]   state_name;
    wire [3:0]        kode_barang;
    wire [DATA_W-1:0] qty;
    wire [DATA_W-1:0] total_harga;
    wire [DATA_W-1:0] uang;
    wire [DATA_W-1:0] kembalian;
    wire              start_kembalian;
    wire              start_motor;

    // Set seluruh uio sebagai input (0) agar aman untuk port data tambahan
    assign uio_oe  = 8'h00;
    assign uio_out = 8'h00;

    // Keluaran utama ke uo_out
    assign uo_out[2:0] = state;
    assign uo_out[3]   = start_kembalian;
    assign uo_out[4]   = start_motor;
    assign uo_out[6:5] = kode_barang[1:0];
    assign uo_out[7]   = (kembalian != 8'd0);

    fsm_vending #(.DATA_W(DATA_W)) u_fsm (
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

    // Hindari warning sinyal tak terpakai pada simulasi/sintesis
    wire _unused = &{ena, state_name, total_harga, uang, qty, kode_barang[3:2], 1'b0};

endmodule
