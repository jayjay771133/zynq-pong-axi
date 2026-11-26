`timescale 1ns/1ps

// btn_sync : 2ff + rise
module tb_btn_sync;

reg  clk, rst_n;
reg  in;
wire level, rise;

integer fail;
integer n_rise;

btn_sync u_dut (.clk(clk), .rst_n(rst_n), .in(in), .level(level), .rise(rise));

always #20 clk = ~clk;

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    in    = 0;
    #100;
    @(negedge clk) rst_n = 1;
    repeat (3) @(posedge clk);

    // 엣지 사이에서 누름
    #7 in = 1;
    repeat (2) @(posedge clk);
    #1;
    if (level != 1 || rise != 1) begin
        $display("[FAIL] 2clk : level=%b rise=%b", level, rise);
        fail = fail + 1;
    end

    // 계속 누르고 있음 -> rise 다시 나오면 안됨
    n_rise = 0;
    repeat (20) begin
        @(posedge clk); #1;
        if (rise) n_rise = n_rise + 1;
    end
    if (n_rise != 0) begin
        $display("[FAIL] hold : rise=%0d", n_rise);
        fail = fail + 1;
    end

    in = 0;
    repeat (4) @(posedge clk);

    n_rise = 0;
    repeat (5) begin
        #13 in = 1;
        repeat (6) begin @(posedge clk); #1; if (rise) n_rise = n_rise + 1; end
        #13 in = 0;
        repeat (6) @(posedge clk);
    end
    if (n_rise != 5) begin
        $display("[FAIL] 5 press : rise=%0d", n_rise);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_btn_sync");
    else           $display("[FAIL] tb_btn_sync : %0d errors", fail);
    $finish;
end

endmodule
