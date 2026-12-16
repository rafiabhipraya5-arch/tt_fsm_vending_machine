`default_nettype none

module fsm_vending #(
    parameter integer DATA_W = 8
)(
    input  wire              clk,
    input  wire              rst_n,
    input  wire              any_key,
    input  wire              enter,
    input  wire              back,
    input  wire              cancel,
    input  wire              kode_valid,
    input  wire [3:0]        kode_in,
    input  wire [DATA_W-1:0] qty_in,
    input  wire [DATA_W-1:0] harga_satuan,
    input  wire [DATA_W-1:0] uang_in,
    input  wire              kembalian_done,
    input  wire              motor_done,

    output reg  [2:0]        state,
    output reg  [8*24-1:0]   state_name,
    output reg  [3:0]        kode_barang,
    output reg  [DATA_W-1:0] qty,
    output reg  [DATA_W-1:0] total_harga,
    output reg  [DATA_W-1:0] uang,
    output reg  [DATA_W-1:0] kembalian,
    output reg               start_kembalian,
    output reg               start_motor
);

    localparam [2:0]
        S0_IDLE                 = 3'd0,
        S1_INPUT_BARANG         = 3'd1,
        S2_JUMLAH_BARANG        = 3'd2,
        S3_INPUT_UANG           = 3'd3,
        S4_VALIDASI_UANG        = 3'd4,
        S5_KELUARKAN_KEMBALIAN  = 3'd5,
        S6_KELUARKAN_BARANG     = 3'd6;

    reg [2:0] next_state;

    // Label nama state untuk pembacaan waveform
    always @(*) begin
        case (state)
            S0_IDLE:                state_name = "S0_IDLE";
            S1_INPUT_BARANG:        state_name = "S1_INPUT_BARANG";
            S2_JUMLAH_BARANG:       state_name = "S2_JUMLAH_BARANG";
            S3_INPUT_UANG:          state_name = "S3_INPUT_UANG";
            S4_VALIDASI_UANG:       state_name = "S4_VALIDASI_UANG";
            S5_KELUARKAN_KEMBALIAN: state_name = "S5_KELUARKAN_KEMBALIAN";
            S6_KELUARKAN_BARANG:    state_name = "S6_KELUARKAN_BARANG";
            default:                state_name = "UNKNOWN";
        endcase
    end

    // Logika next_state sesuai diagram
    always @(*) begin
        next_state = state;
        case (state)
            S0_IDLE: begin
                if (any_key)
                    next_state = S1_INPUT_BARANG;
            end

            S1_INPUT_BARANG: begin
                if (cancel)
                    next_state = S0_IDLE;
                else if (back)
                    next_state = S1_INPUT_BARANG;
                else if (enter && kode_valid)
                    next_state = S2_JUMLAH_BARANG;
            end

            S2_JUMLAH_BARANG: begin
                if (cancel)
                    next_state = S0_IDLE;
                else if (back)
                    next_state = S1_INPUT_BARANG;
                else if (enter && (qty_in > {DATA_W{1'b0}}))
                    next_state = S3_INPUT_UANG;
            end

            S3_INPUT_UANG: begin
                if (cancel)
                    next_state = S0_IDLE;
                else if (enter)
                    next_state = S4_VALIDASI_UANG;
            end

            S4_VALIDASI_UANG: begin
                if (cancel)
                    next_state = S0_IDLE;
                else if (uang < total_harga)
                    next_state = S3_INPUT_UANG;
                else
                    next_state = S5_KELUARKAN_KEMBALIAN;
            end

            S5_KELUARKAN_KEMBALIAN: begin
                if ((kembalian == {DATA_W{1'b0}}) || kembalian_done)
                    next_state = S6_KELUARKAN_BARANG;
            end

            S6_KELUARKAN_BARANG: begin
                if (motor_done)
                    next_state = S0_IDLE;
            end

            default: next_state = S0_IDLE;
        endcase
    end

    // Register state dan datapath
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= S0_IDLE;
            kode_barang     <= 4'd0;
            qty             <= {DATA_W{1'b0}};
            total_harga     <= {DATA_W{1'b0}};
            uang            <= {DATA_W{1'b0}};
            kembalian       <= {DATA_W{1'b0}};
            start_kembalian <= 1'b0;
            start_motor     <= 1'b0;
        end else begin
            state           <= next_state;
            start_kembalian <= 1'b0;
            start_motor     <= 1'b0;

            if ((next_state == S0_IDLE) && (state != S0_IDLE)) begin
                kode_barang <= 4'd0;
                qty         <= {DATA_W{1'b0}};
                total_harga <= {DATA_W{1'b0}};
                uang        <= {DATA_W{1'b0}};
                kembalian   <= {DATA_W{1'b0}};
            end else begin
                // Kunci kode barang saat transisi valid S1 -> S2
                if ((state == S1_INPUT_BARANG) && (next_state == S2_JUMLAH_BARANG))
                    kode_barang <= kode_in;

                // Kunci jumlah dan total harga saat transisi valid S2 -> S3
                if ((state == S2_JUMLAH_BARANG) && (next_state == S3_INPUT_UANG)) begin
                    qty         <= qty_in;
                    total_harga <= harga_satuan * qty_in;
                end

                // Simpan nilai uang saat berada di S3 (sebelum masuk S4)
                if (state == S3_INPUT_UANG)
                    uang <= uang_in;

                // Evaluasi selisih saat transisi valid S4 -> S5
                if ((state == S4_VALIDASI_UANG) && (next_state == S5_KELUARKAN_KEMBALIAN)) begin
                    kembalian <= uang - total_harga;
                    if ((uang - total_harga) > {DATA_W{1'b0}})
                        start_kembalian <= 1'b1;
                end

                // Picu motor saat transisi valid S5 -> S6
                if ((state == S5_KELUARKAN_KEMBALIAN) && (next_state == S6_KELUARKAN_BARANG))
                    start_motor <= 1'b1;
            end
        end
    end

endmodule
