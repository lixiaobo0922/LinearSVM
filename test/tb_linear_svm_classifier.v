`timescale 1ns/1ps

module tb_linear_svm_classifier;

    // 使用不同的名称避免全局冲突
    parameter TB_DATA_WIDTH = 16;
    parameter TB_FEAT_COUNT = 4;
    
    reg clk;
    reg rst_n;
    reg i_valid;
    reg [63:0] i_features_flat;
    wire o_valid;
    wire o_class;

    linear_svm_classifier #(
        .DATA_WIDTH(TB_DATA_WIDTH),
        .FEATURE_COUNT(TB_FEAT_COUNT)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .i_valid(i_valid),
        .i_features_flat(i_features_flat),
        .o_valid(o_valid),
        .o_class(o_class)
    );

    always #5 clk = ~clk; 

    initial begin
        clk = 0; rst_n = 0; i_valid = 0; i_features_flat = 0;
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_linear_svm_classifier);

        #20 rst_n = 1;

        // Test Case 1: [1, 2, -3, -4] => 1*10 + 2*20 + (-3)*(-5) + (-4)*(-15) + 5 = 10+40+15+60+5 = 130
        @(posedge clk);
        i_valid <= 1'b1;
        i_features_flat <= {16'shFFFC, 16'shFFFD, 16'sh0002, 16'sh0001}; // {-4, -3, 2, 1}
        @(posedge clk);
        i_valid <= 1'b0;

        wait(o_valid);
        $display("Result Class: %b", o_class);
        
        #100 $finish;
    end
endmodule