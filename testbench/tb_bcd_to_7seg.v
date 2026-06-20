`timescale 1ns / 1ps
//已测
module tb_bcd_to_7seg();

    reg [3:0] bcd;
    wire [7:0] seg;

    bcd_to_7seg uut (
        .bcd(bcd),
        .seg(seg)
    );

    initial begin
        for (bcd = 0; bcd <= 9; bcd = bcd + 1) begin
            #10;
            $display("bcd=%0d, seg=%h", bcd, seg);
        end
        #10;
        $finish;
    end

endmodule