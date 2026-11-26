`timescale 1ns/1ps

module tb_paddle;

reg clk, rst_n;
reg frame_tick, play, init;
reg btn_up, btn_down;
reg [3:0] speed;
wire [9:0] paddle_y;

integer fail;
integer i;

paddle_ctrl dut (
    .clk(clk), .rst_n(rst_n),
    .frame_tick(frame_tick), .play(play), .init(init),
    .btn_up(btn_up), .btn_down(btn_down),
    .speed(speed),
    .paddle_y(paddle_y)
);

always #20 clk = ~clk;

// frame_tick 한 번 = 1클럭 펄스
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
    btn_up = 0; btn_down = 0;
    speed = 5;

    #100;
    @(negedge clk) rst_n = 1;

    btn_up = 1;
    for (i = 0; i < 5; i = i + 1) one_frame;
    // 208 - 5*5
    if (paddle_y != 183) begin
        $display("[FAIL] up : paddle_y=%0d", paddle_y);
        fail = fail + 1;
    end

    btn_up = 0; btn_down = 1;
    for (i = 0; i < 60; i = i + 1) one_frame;
    if (paddle_y != 416) begin
        $display("[FAIL] bottom : paddle_y=%0d", paddle_y);
        fail = fail + 1;
    end

    @(negedge clk) init = 1;
    @(negedge clk) init = 0;
    if (paddle_y != 208) begin
        $display("[FAIL] init : paddle_y=%0d", paddle_y);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_paddle");
    else           $display("[FAIL] tb_paddle : %0d errors", fail);
    $finish;
end

endmodule
