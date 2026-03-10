/**
 * @module linear_svm_classifier
 * @brief 针对 Icarus Verilog 优化的线性 SVM 分类器
 */
module linear_svm_classifier #(
    parameter DATA_WIDTH    = 16,
    parameter FEATURE_COUNT = 4
) (
    input  wire                    clk,
    input  wire                    rst_n,
    input  wire                    i_valid,
    input  wire signed [DATA_WIDTH*FEATURE_COUNT-1:0] i_features_flat, // 使用扁平化输入
    output wire                    o_valid,
    output reg                     o_class
);

    //================================================================
    // 模型参数与信号定义
    //================================================================
    reg signed [DATA_WIDTH-1:0] w [0:FEATURE_COUNT-1];
    reg signed [DATA_WIDTH-1:0] b;

    initial begin
        // 手动初始化权重，确保 Icarus 兼容性
        w[0] = 16'd10; w[1] = 16'd20; w[2] = -16'd5; w[3] = -16'd15;
        b = 16'd5;
    end

    localparam PROD_WIDTH = 2 * DATA_WIDTH;
    localparam SUM_WIDTH  = PROD_WIDTH + 3; // 预留进位空间

    reg signed [DATA_WIDTH-1:0] features_s0 [0:FEATURE_COUNT-1];
    reg signed [PROD_WIDTH-1:0] products_s1 [0:FEATURE_COUNT-1];
    reg signed [PROD_WIDTH:0]   sum_s2 [0:1];
    reg signed [SUM_WIDTH-1:0]  final_sum_s3;
    reg valid_s0, valid_s1, valid_s2, valid_s3, valid_s4;

    //================================================================
    // 流水线逻辑 
    //================================================================
    
    // Stage 0: 展开输入
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_s0 <= 1'b0;
        end else begin
            valid_s0 <= i_valid;
            if (i_valid) begin
                features_s0[0] <= i_features_flat[15:0];
                features_s0[1] <= i_features_flat[31:16];
                features_s0[2] <= i_features_flat[47:32];
                features_s0[3] <= i_features_flat[63:48];
            end
        end
    end

    // Stage 1: 乘法
    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_s1 <= 1'b0;
        end else begin
            valid_s1 <= valid_s0;
            if (valid_s0) begin
                for (i = 0; i < FEATURE_COUNT; i = i + 1)
                    products_s1[i] <= features_s0[i] * w[i];
            end
        end
    end

    // Stage 2: 加法树 L1
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_s2 <= 1'b0;
        end else begin
            valid_s2 <= valid_s1;
            if (valid_s1) begin
                sum_s2[0] <= products_s1[0] + products_s1[1];
                sum_s2[1] <= products_s1[2] + products_s1[3];
            end
        end
    end

    // Stage 3: 最终求和 + 偏置
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            valid_s3 <= 1'b0;
        end else begin
            valid_s3 <= valid_s2;
            if (valid_s2)
                final_sum_s3 <= sum_s2[0] + sum_s2[1] + b;
        end
    end

    // Stage 4: 输出
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            o_class <= 1'b0;
            valid_s4 <= 1'b0;
        end else begin
            valid_s4 <= valid_s3;
            if (valid_s3)
                o_class <= (final_sum_s3 >= 0);
        end
    end

    assign o_valid = valid_s4;

endmodule