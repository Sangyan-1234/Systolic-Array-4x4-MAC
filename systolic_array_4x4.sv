`timescale 1ns/1ps

module pe #(
    parameter DATA_W = 8,
    parameter ACC_W  = 32
)(
    input  logic              clk,
    input  logic              rst_n,
    input  logic              en,
    input  logic [DATA_W-1:0] a_in,
    input  logic [DATA_W-1:0] b_in,
    output logic [DATA_W-1:0] a_out,
    output logic [DATA_W-1:0] b_out,
    output logic [ACC_W-1:0]  acc_out
);
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_out   <= '0;
            b_out   <= '0;
            acc_out <= '0;
        end else if (en) begin
            a_out   <= a_in;
            b_out   <= b_in;
            acc_out <= acc_out + (a_in * b_in);
        end
    end
endmodule

module systolic_array_4x4 #(
    parameter N      = 4,
    parameter DATA_W = 8,
    parameter ACC_W  = 32
)(
    input  logic              clk,
    input  logic              rst_n,
    input  logic              en,
    input  logic [DATA_W-1:0] a_in [0:N-1],
    input  logic [DATA_W-1:0] b_in [0:N-1],
    output logic [ACC_W-1:0]  c_out [0:N-1][0:N-1]
);
    logic [DATA_W-1:0] a_wire [0:N-1][0:N];
    logic [DATA_W-1:0] b_wire [0:N][0:N-1];

    genvar i, j;
    generate
        for (i = 0; i < N; i++) begin : gen_row_in
            assign a_wire[i][0] = a_in[i];
        end
        for (j = 0; j < N; j++) begin : gen_col_in
            assign b_wire[0][j] = b_in[j];
        end

        for (i = 0; i < N; i++) begin : gen_row
            for (j = 0; j < N; j++) begin : gen_col
                pe #(
                    .DATA_W(DATA_W),
                    .ACC_W (ACC_W)
                ) u_pe (
                    .clk     (clk),
                    .rst_n   (rst_n),
                    .en      (en),
                    .a_in    (a_wire[i][j]),
                    .b_in    (b_wire[i][j]),
                    .a_out   (a_wire[i][j+1]),
                    .b_out   (b_wire[i+1][j]),
                    .acc_out (c_out[i][j])
                );
            end
        end
    endgenerate
endmodule
