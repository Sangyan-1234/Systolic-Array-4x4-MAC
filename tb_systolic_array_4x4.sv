`timescale 1ns/1ps

module tb_systolic_array_4x4;
    localparam N      = 4;
    localparam DATA_W = 8;
    localparam ACC_W  = 32;

    logic              clk = 0;
    logic              rst_n = 0;
    logic              en = 0;
    logic [DATA_W-1:0] a_in [0:N-1];
    logic [DATA_W-1:0] b_in [0:N-1];
    logic [ACC_W-1:0]  c_out [0:N-1][0:N-1];

    always #5 clk = ~clk;

    systolic_array_4x4 #(
        .N(N), .DATA_W(DATA_W), .ACC_W(ACC_W)
    ) dut (.*);

    // Test matrices and golden reference
    logic [DATA_W-1:0] A [0:N-1][0:N-1];
    logic [DATA_W-1:0] B [0:N-1][0:N-1];
    logic [ACC_W-1:0]  C_ref [0:N-1][0:N-1];
    int errors = 0;

    initial begin
        // Initialize inputs
        for (int i = 0; i < N; i++) begin
            a_in[i] = '0;
            b_in[i] = '0;
        end

        // Populate A and B matrices
        for (int i = 0; i < N; i++) begin
            for (int j = 0; j < N; j++) begin
                A[i][j]     = i + j + 1;
                B[i][j]     = (i == j) ? 8'd2 : 8'd1;
                C_ref[i][j] = '0;
            end
        end

        // Compute golden reference matrix product C_ref = A * B
        for (int i = 0; i < N; i++)
            for (int j = 0; j < N; j++)
                for (int k = 0; k < N; k++)
                    C_ref[i][j] += A[i][k] * B[k][j];

        // Reset
        repeat (3) @(posedge clk);
        rst_n = 1;
        en    = 1;

        // Feed skewed wavefronts (total 3*N - 2 cycles)
        for (int t = 0; t < 3*N - 1; t++) begin
            @(negedge clk);
            for (int i = 0; i < N; i++) begin
                if (t >= i && (t - i) < N)
                    a_in[i] = A[i][t - i];
                else
                    a_in[i] = '0;
            end
            for (int j = 0; j < N; j++) begin
                if (t >= j && (t - j) < N)
                    b_in[j] = B[t - j][j];
                else
                    b_in[j] = '0;
            end
        end

        // Drain pipeline
        repeat (2) @(posedge clk);
        en = 0;

        // Verify all 16 MAC outputs against golden model
        for (int i = 0; i < N; i++) begin
            for (int j = 0; j < N; j++) begin
                if (c_out[i][j] !== C_ref[i][j]) begin
                    $display("ERROR at C[%0d][%0d]: Got %0d | Exp %0d", i, j, c_out[i][j], C_ref[i][j]);
                    errors++;
                end else begin
                    $display("PASS  at C[%0d][%0d]: %0d", i, j, c_out[i][j]);
                end
            end
        end

        if (errors == 0)
            $display("==== 4x4 SYSTOLIC ARRAY VERIFICATION PASSED (0 ERRORS) ====");
        else
            $display("==== 4x4 SYSTOLIC ARRAY VERIFICATION FAILED (%0d ERRORS) ====", errors);

        $finish;
    end
endmodule
