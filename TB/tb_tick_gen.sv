// tick_gen tb
// TICK_MAX 10으로 줄여서 확인
`timescale 1ns/1ps

module tb_tick_gen;

reg clk;
reg rst_n;
wire frame_tick;

integer fail;
integer cnt;

tick_gen #(.TICK_MAX(10)) dut (
    .clk(clk),
    .rst_n(rst_n),
    .frame_tick(frame_tick)
);

always #20 clk = ~clk;

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;

    #50;
    if (frame_tick !== 0) begin
        $display("[FAIL] reset : frame_tick=%b", frame_tick);
        fail = fail + 1;
    end

    @(negedge clk);
    rst_n = 1;

    // cnt 0부터 세니까 9클럭 뒤
    repeat (9) @(posedge clk);
    #1;
    if (frame_tick !== 1) begin
        $display("[FAIL] 9clk : frame_tick=%b cnt=%0d", frame_tick, dut.cnt);
        fail = fail + 1;
    end

    cnt = 0;
    repeat (100) begin
        @(posedge clk); #1;
        if (frame_tick) cnt = cnt + 1;
    end
    if (cnt != 10) begin
        $display("[FAIL] 100clk : tick=%0d", cnt);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_tick_gen");
    else           $display("[FAIL] tb_tick_gen : %0d errors", fail);
    $finish;
end

endmodule
