`timescale 1ns/1ps

module tb_score;

reg clk, rst_n;
reg init, hit;
wire [15:0] score;
wire win;

integer fail;
integer i;

score_counter dut (.clk(clk), .rst_n(rst_n), .init(init), .hit(hit), .score(score), .win(win));

always #20 clk = ~clk;

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0; init = 0; hit = 0;
    #100;
    @(negedge clk) rst_n = 1;

    for (i = 0; i < 3; i = i + 1) begin
        @(negedge clk) hit = 1;
        @(negedge clk) hit = 0;
    end
    if (score != 3) begin $display("[FAIL] 3 hit : score=%0d", score); fail = fail + 1; end

    @(negedge clk) init = 1;
    @(negedge clk) init = 0;
    if (score != 0) begin $display("[FAIL] init : score=%0d", score); fail = fail + 1; end

    for (i = 0; i < 99; i = i + 1) begin
        @(negedge clk) hit = 1;
        @(negedge clk) hit = 0;
    end
    if (score != 99 || win != 1) begin
        $display("[FAIL] 99 : score=%0d win=%b", score, win);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_score");
    else           $display("[FAIL] tb_score : %0d errors", fail);
    $finish;
end

endmodule
