//==============================================================
// ball_ctrl : 공 위치와 방향 (25MHz 도메인)
//   - dir = 1 : 오른쪽 / 아래,  dir = 0 : 왼쪽 / 위
//   - 프레임마다 speed_x, speed_y 픽셀씩 이동 (CPU가 CONFIG로 정함)
//   - 벽/패들에 닿으면 collision_detect가 flip을 줌
//==============================================================
`timescale 1ns/1ps

module ball_ctrl (clk, rst_n, frame_tick, play, init, flip_x, flip_y,
                  speed_x, speed_y, ball_x, ball_y, dir_x, dir_y);

input        clk, rst_n;
input        frame_tick, play, init;
input        flip_x, flip_y;     // 방향 반전 요청
input  [3:0] speed_x;            // CONFIG[3:0] (기본 3)
input  [3:0] speed_y;            // CONFIG[7:4] (기본 2)
output [9:0] ball_x, ball_y;     // 공 왼쪽 위 좌표
output       dir_x, dir_y;

wire         clk, rst_n, frame_tick, play, init, flip_x, flip_y;
wire   [3:0] speed_x, speed_y;
reg    [9:0] ball_x, ball_y;
reg          dir_x, dir_y;

localparam [9:0] X_INIT = 10'd316;   // 화면 가운데 (320 - 4)
localparam [9:0] Y_INIT = 10'd236;   // (240 - 4)

wire       move      = frame_tick && play;
wire       new_dir_x = flip_x ? ~dir_x : dir_x;
wire       new_dir_y = flip_y ? ~dir_y : dir_y;
wire [9:0] sx        = {6'd0, speed_x};
wire [9:0] sy        = {6'd0, speed_y};

// ---- 방향 ----
always @(posedge clk or negedge rst_n) begin
        if (!rst_n)     dir_x <= 1'b1;
        else if (init)  dir_x <= 1'b1;
        else if (move)  dir_x <= new_dir_x;
end

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)     dir_y <= 1'b1;
        else if (init)  dir_y <= 1'b1;
        else if (move)  dir_y <= new_dir_y;
end

// ---- 위치 : 새 방향으로 이동, 0 밑으로는 안 내려감 ----
always @(posedge clk or negedge rst_n) begin
        if (!rst_n)                 ball_x <= X_INIT;
        else if (init)              ball_x <= X_INIT;
        else if (move && new_dir_x) ball_x <= ball_x + sx;
        else if (move)              ball_x <= (ball_x >= sx) ? ball_x - sx : 10'd0;
end

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)                 ball_y <= Y_INIT;
        else if (init)              ball_y <= Y_INIT;
        else if (move && new_dir_y) ball_y <= ball_y + sy;
        else if (move)              ball_y <= (ball_y >= sy) ? ball_y - sy : 10'd0;
end

endmodule
