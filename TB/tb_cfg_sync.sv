`timescale 1ns/1ps

module tb_cfg_sync;

reg        clk;
reg        rst_n;
reg  [3:0] cfg_data;
reg        cfg_toggle;
wire [3:0] ball_speed, paddle_speed;

integer fail;

cfg_sync dut (
    .clk(clk), .rst_n(rst_n),
    .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
    .ball_speed(ball_speed), .paddle_speed(paddle_speed)
);

always #20 clk = ~clk;

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    cfg_data = 4'b0101;
    cfg_toggle = 0;

    #100;
    @(negedge clk) rst_n = 1;
    @(posedge clk); #1;
    if (ball_speed != 5 || paddle_speed != 5) begin
        $display("[FAIL] reset : ball=%0d paddle=%0d", ball_speed, paddle_speed);
        fail = fail + 1;
    end

    // ball 느림(0), paddle 빠름(2)
    #7;
    cfg_data = 4'b1000;
    cfg_toggle = 1;
    repeat (5) @(posedge clk); #1;
    if (ball_speed != 1 || paddle_speed != 10) begin
        $display("[FAIL] toggle : ball=%0d paddle=%0d", ball_speed, paddle_speed);
        fail = fail + 1;
    end

    // toggle 안 바꾸면 반영되면 안됨
    #7 cfg_data = 4'b0110;
    repeat (10) @(posedge clk); #1;
    if (ball_speed != 1 || paddle_speed != 10) begin
        $display("[FAIL] no toggle : ball=%0d paddle=%0d", ball_speed, paddle_speed);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_cfg_sync");
    else           $display("[FAIL] tb_cfg_sync : %0d errors", fail);
    $finish;
end

endmodule
