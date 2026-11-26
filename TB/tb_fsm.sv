`timescale 1ns/1ps

module tb_fsm;

reg clk, rst_n;
reg start, pause, soft_reset, miss, win;
wire [1:0] state;
wire play, init;

integer fail;

localparam OVER = 2'd0;
localparam PLAY = 2'd1;

game_fsm dut (
    .clk(clk), .rst_n(rst_n),
    .start(start), .pause(pause), .soft_reset(soft_reset),
    .miss(miss), .win(win),
    .state(state), .play(play), .init(init)
);

always #20 clk = ~clk;

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    start = 0;
    pause = 0;
    soft_reset = 0;
    miss = 0;
    win = 0;

    #100;
    @(negedge clk) rst_n = 1;

    // OVER -> PLAY
    @(negedge clk) start = 1;
    #1;
    if (init != 1) begin $display("[FAIL] start : init=%b", init); fail = fail + 1; end
    @(negedge clk) start = 0;
    if (state != PLAY || play != 1) begin
        $display("[FAIL] start : state=%0d play=%b", state, play);
        fail = fail + 1;
    end

    @(negedge clk) pause = 1;
    #1;
    if (play != 0 || state != PLAY) begin
        $display("[FAIL] pause : play=%b state=%0d", play, state);
        fail = fail + 1;
    end
    @(negedge clk) pause = 0;

    @(negedge clk) miss = 1;
    @(negedge clk) miss = 0;
    if (state != OVER) begin $display("[FAIL] miss : state=%0d", state); fail = fail + 1; end

    // 다시 시작했다가 soft_reset
    @(negedge clk) start = 1;
    @(negedge clk) start = 0;
    @(negedge clk) soft_reset = 1;
    @(negedge clk) soft_reset = 0;
    if (state != OVER) begin $display("[FAIL] soft_reset : state=%0d", state); fail = fail + 1; end

    if (fail == 0) $display("[PASS] tb_fsm");
    else           $display("[FAIL] tb_fsm : %0d errors", fail);
    $finish;
end

endmodule
