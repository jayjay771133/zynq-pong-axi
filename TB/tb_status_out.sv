`timescale 1ns/1ps

module tb_status_out;

reg clk, rst_n;
reg frame_tick;
reg [1:0] state;
reg [15:0] score;
reg [9:0] ball_x, ball_y, paddle_y;
wire [47:0] status_data;
wire status_toggle;

integer fail;

status_out dut (
    .clk(clk), .rst_n(rst_n), .frame_tick(frame_tick),
    .state(state), .score(score),
    .ball_x(ball_x), .ball_y(ball_y), .paddle_y(paddle_y),
    .status_data(status_data), .status_toggle(status_toggle)
);

always #20 clk = ~clk;

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    frame_tick = 0;
    state = 1; score = 42;
    ball_x = 316; ball_y = 236; paddle_y = 208;

    #100;
    @(negedge clk) rst_n = 1;

    @(negedge clk) frame_tick = 1;
    @(negedge clk) frame_tick = 0;
    // {paddle_y, ball_y, ball_x, state, score}
    if (status_data !== {10'd208, 10'd236, 10'd316, 2'd1, 16'd42} || status_toggle !== 1'b1) begin
        $display("[FAIL] pack : data=%h toggle=%b", status_data, status_toggle);
        fail = fail + 1;
    end

    // 다음 tick 전에는 안 바뀌어야 함
    score = 43;
    repeat (5) @(negedge clk);
    if (status_data[15:0] != 42) begin
        $display("[FAIL] hold : score=%0d", status_data[15:0]);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_status_out");
    else           $display("[FAIL] tb_status_out : %0d errors", fail);
    $finish;
end

endmodule
