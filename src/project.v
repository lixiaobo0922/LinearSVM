`default_nettype none

module tt_um_linear_svm_classifier (
    input  wire [7:0] ui_in,    // 专用输入: 8-bit 数据输入
    output wire [7:0] uo_out,   // 专用输出: [0] 为分类结果, [1] 为有效标志
    input  wire [7:0] uio_in,   // IO 引脚输入: [0] 为 load_en
    output wire [7:0] uio_out,  // IO 引脚输出
    output wire [7:0] uio_oe,   // IO 引脚使能
    input  wire       ena,      // 始终为 1
    input  wire       clk,      // 时钟
    input  wire       rst_n     // 复位 (低电平有效)
);

    // 参数定义
    localparam DATA_WIDTH = 16;
    localparam FEATURE_COUNT = 4;
    localparam TOTAL_BITS = DATA_WIDTH * FEATURE_COUNT; // 64 bits

    // 内部信号
    reg [TOTAL_BITS-1:0] shift_reg;
    reg [3:0] byte_count;
    reg svm_i_valid;
    wire svm_o_valid;
    wire svm_o_class;

    // IO 引脚配置
    assign uio_oe = 8'b00000000; // 全部设为输入
    assign uio_out = 8'b00000000;

    // 分时复用数据加载逻辑 (Defensive Loading)
    always @(posedge clk) begin
        if (!rst_n) begin
            shift_reg <= 0;
            byte_count <= 0;
            svm_i_valid <= 0;
        end else begin
            // 当 uio_in[0] (load_en) 为高时，逐字节移位载入
            if (uio_in[0]) begin
                if (byte_count < 8) begin
                    shift_reg <= {shift_reg[55:0], ui_in};
                    byte_count <= byte_count + 1;
                    svm_i_valid <= 0;
                end else if (byte_count == 8) begin
                    svm_i_valid <= 1; // 载入完成，触发 SVM 计算
                    byte_count <= 0;  // 重置计数器
                end
            end else begin
                svm_i_valid <= 0;
                byte_count <= 0;
            end
        end
    end

    // 实例化你的 SVM 核心模块
    linear_svm_classifier #(
        .DATA_WIDTH(DATA_WIDTH),
        .FEATURE_COUNT(FEATURE_COUNT)
    ) svm_inst (
        .clk(clk),
        .rst_n(rst_n),
        .i_valid(svm_i_valid),
        .i_features_flat(shift_reg), // 使用你修改后的扁平化接口
        .o_valid(svm_o_valid),
        .o_class(svm_o_class)
    );

    // 输出映射
    assign uo_out[0] = svm_o_class;
    assign uo_out[1] = svm_o_valid;
    assign uo_out[7:2] = 6'b000000; // 闲置引脚拉低

endmodule