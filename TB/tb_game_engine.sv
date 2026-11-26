`timescale 1ns/1ps

// game_engine : fsm + paddle + ball + collision + score 같이 돌려보기
// frame_tick은 tb에서 8클럭마다 넣음
module tb_game_engine;

reg clk, rst_n;
reg frame_tick;
reg btn_up, btn_down;
reg start;
wire [1:0] state;
wire [15:0] score;
wire [9:0] ball_x, ball_y, paddle_y;

integer fail;
integer t = 0;
integer k;
reg follow;     // 1이면 공 따라감, 0이면 피함

game_engine dut (
    .clk(clk), .rst_n(rst_n),
    .frame_tick(frame_tick),
    .btn_up(btn_up), .btn_down(btn_down),
    .start(start), .pause(1'b0), .soft_reset(1'b0),
    .ball_speed(4'd5), .paddle_speed(4'd5),
    .state(state), .score(score),
    .ball_x(ball_x), .ball_y(ball_y), .paddle_y(paddle_y)
);

always #20 clk = ~clk;

always @(posedge clk) begin
    t <= t + 1;
    frame_tick <= (t % 8 == 7);
end

// 사람 대신 버튼 누르기
always @(negedge clk) begin
    if (follow) begin
        btn_up   <= (ball_y + 4 < paddle_y + 28);
        btn_down <= (ball_y + 4 > paddle_y + 36);
    end else begin
        btn_up   <= (ball_y >= 240);
        btn_down <= (ball_y < 240);
    end
end

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    start = 0;
    follow = 1;

    #100;
    @(negedge clk) rst_n = 1;

    @(negedge clk) start = 1;
    @(negedge clk) start = 0;
    if (state != 1) begin $display("[FAIL] start : state=%0d", state); fail = fail + 1; end

    k = 0;
    while (score < 3 && k < 50000) begin @(negedge clk); k = k + 1; end
    if (score < 3) begin $display("[FAIL] follow : score=%0d", score); fail = fail + 1; end

    follow = 0;
    k = 0;
    while (state == 1 && k < 50000) begin @(negedge clk); k = k + 1; end
    if (state != 0) begin $display("[FAIL] avoid : state=%0d", state); fail = fail + 1; end

    if (fail == 0) $display("[PASS] tb_game_engine");
    else           $display("[FAIL] tb_game_engine : %0d errors", fail);
    $finish;
end

endmodule
