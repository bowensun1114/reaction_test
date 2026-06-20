//4位数码管动态扫描(验证通过）
module display_driver (
    input  clk_1ms,              // 1kHz扫描时钟
    input  rst_n,
    input  [7:0] data0, data1, data2, data3,  // 4位段码（已编码）
    output reg [7:0] seg,         // 段码输出
    output reg [3:0] an           // 位选输出（低有效）
);

    reg [1:0] scan_cnt;

    always @(posedge clk_1ms or negedge rst_n) begin
        if (!rst_n) begin
            scan_cnt <= 0;
            seg <= 8'hFF;
            an <= 4'b1111;
        end else begin
            case (scan_cnt)
                2'b00: begin seg <= data0; an <= 4'b1110; end
                2'b01: begin seg <= data1; an <= 4'b1101; end
                2'b10: begin seg <= data2; an <= 4'b1011; end
                2'b11: begin seg <= data3; an <= 4'b0111; end
            endcase
            scan_cnt <= scan_cnt + 1;
        end
    end
endmodule

//将BCD码转为段码
//Basys 3: 共阳极数码管，段选低有效（0=亮，1=灭）
//编码分配：
//  0-9: 数字段码
//  A: "----"（仅G段亮）
//  B: "||||"（仅B+C段亮，右列竖线）
//  C-F: "FaiL" 失败显示
module bcd_to_7seg (
    input  [3:0] bcd,
    output reg [7:0] seg
);
    always @(*) begin
        case (bcd)
            // 数字 0-9
            4'h0: seg = 8'hC0;   // A+B+C+D+E+F
            4'h1: seg = 8'hCF;   // E+F（左列竖线，与右列|区分）
            4'h2: seg = 8'hA4;   // A+B+D+E+G
            4'h3: seg = 8'hB0;   // A+B+C+D+G
            4'h4: seg = 8'h99;   // B+C+F+G
            4'h5: seg = 8'h92;   // A+C+D+F+G
            4'h6: seg = 8'h82;   // A+C+D+E+F+G
            4'h7: seg = 8'hF8;   // A+B+C
            4'h8: seg = 8'h80;   // 全亮
            4'h9: seg = 8'h90;   // A+B+C+D+F+G
            // 特殊字符
            4'hA: seg = 8'hBF;   // "----": 仅G段亮（中间横线）
            4'hB: seg = 8'hF9;   // "||||": 仅B+C亮（右列竖线）
            4'hC: seg = 8'h8E;   // "F": A+E+F+G
            4'hD: seg = 8'hA0;   // "a": A+B+C+D+E+G（七段管近似）
            4'hE: seg = 8'hEF;   // "i": 仅E段亮（七段管近似）
            4'hF: seg = 8'hC7;   // "L": D+E+F
            default: seg = 8'hFF;
        endcase
    end
endmodule