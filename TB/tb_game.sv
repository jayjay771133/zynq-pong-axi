`timescale 1ns/1ps

// game_core_top 전체. status_data만 보고 확인 (ps가 읽는 값)
// TICK_MAX 20으로 줄임, status_toggle 한번 바뀌면 1프레임
module tb_game;

reg clk, rst_n;
reg [2:0] btn;
reg axi_pause;
wire [47:0] status_data;
wire status_toggle;

wire [15:0] score    = status_data[15:0];
wire [1:0]  state    = status_data[17:16];
wire [9:0]  ball_x   = status_data[27:18];
wire [9:0]  ball_y   = status_data[37:28];
wire [9:0]  paddle_y = status_data[47:38];

integer fail;
integer k;
reg [9:0] x_save;
reg follow;

game_core_top dut (
    .clk(clk), .rst_n(rst_n), .btn(btn),
    .axi_start(1'b0), .axi_pause(axi_pause), .axi_soft_reset(1'b0),
    .cfg_data(4'b0101), .cfg_toggle(1'b0),
    .status_data(status_data), .status_toggle(status_toggle)
);

defparam dut.u_input.u_tick.TICK_MAX = 20;

always #20 clk = ~clk;

always @(negedge clk) begin
    if (follow) begin
        btn[0] <= (ball_y + 4 < paddle_y + 28);
        btn[1] <= (ball_y + 4 > paddle_y + 36);
    end else begin
        btn[0] <= (ball_y >= 240);
        btn[1] <= (ball_y < 240);
    end
end

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    btn = 0;
    axi_pause = 0;
    follow = 1;

    #100;
    @(negedge clk) rst_n = 1;

    // 보드 시작 버튼
    btn[2] = 1;
    repeat (4) @(negedge clk);
    btn[2] = 0;
    repeat (2) @(status_toggle);
    if (state != 1) begin $display("[FAIL] start : state=%0d", state); fail = fail + 1; end

    k = 0;
    while (score < 2 && k < 2000) begin @(status_toggle); k = k + 1; end
    if (score < 2) begin $display("[FAIL] follow : score=%0d", score); fail = fail + 1; end

    axi_pause = 1;
    repeat (2) @(status_toggle);
    x_save = ball_x;
    repeat (3) @(status_toggle);
    if (ball_x != x_save) begin $display("[FAIL] pause : x=%0d -> %0d", x_save, ball_x); fail = fail + 1; end
    axi_pause = 0;

    follow = 0;
    k = 0;
    while (state == 1 && k < 2000) begin @(status_toggle); k = k + 1; end
    if (state != 0) begin $display("[FAIL] avoid : state=%0d", state); fail = fail + 1; end

    if (fail == 0) $display("[PASS] tb_game");
    else           $display("[FAIL] tb_game : %0d errors", fail);
    $finish;
end

endmodule
