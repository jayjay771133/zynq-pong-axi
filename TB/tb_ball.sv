`timescale 1ns/1ps

module tb_ball;

reg clk, rst_n;
reg frame_tick, play, init;
reg flip_x, flip_y;
reg [3:0] speed;
wire [9:0] ball_x, ball_y;
wire dir_x, dir_y;

integer fail;
integer i;

ball_ctrl dut (
    .clk(clk), .rst_n(rst_n),
    .frame_tick(frame_tick), .play(play), .init(init),
    .flip_x(flip_x), .flip_y(flip_y),
    .speed_x(speed), .speed_y(speed),
    .ball_x(ball_x), .ball_y(ball_y),
    .dir_x(dir_x), .dir_y(dir_y)
);

always #20 clk = ~clk;

task one_frame;
begin
    @(negedge clk) frame_tick = 1;
    @(negedge clk) frame_tick = 0;
end
endtask

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    frame_tick = 0; play = 1; init = 0;
    flip_x = 0; flip_y = 0;
    speed = 5;

    #100;
    @(negedge clk) rst_n = 1;

    for (i = 0; i < 4; i = i + 1) one_frame;
    if (ball_x != 336 || ball_y != 256) begin
        $display("[FAIL] move : x=%0d y=%0d", ball_x, ball_y);
        fail = fail + 1;
    end

    // 벽에 닿았다고 치고 flip_x
    @(negedge clk) begin frame_tick = 1; flip_x = 1; end
    @(negedge clk) begin frame_tick = 0; flip_x = 0; end
    if (dir_x != 0 || ball_x != 331) begin
        $display("[FAIL] flip_x : dir=%b x=%0d", dir_x, ball_x);
        fail = fail + 1;
    end

    @(negedge clk) init = 1;
    @(negedge clk) init = 0;
    if (ball_x != 316 || ball_y != 236) begin
        $display("[FAIL] init : x=%0d y=%0d", ball_x, ball_y);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_ball");
    else           $display("[FAIL] tb_ball : %0d errors", fail);
    $finish;
end

endmodule
