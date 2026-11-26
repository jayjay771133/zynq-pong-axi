//==============================================================
// paddle_ctrl : 왼쪽 패들 위아래 이동 (25MHz 도메인)
//   - 프레임마다 한 번(frame_tick) speed 픽셀씩 움직임
//   - speed는 CPU가 CONFIG 레지스터로 정함 (기본 4)
//   - 화면 밖으로 안 나가게 0 ~ Y_MAX로 자름
//==============================================================
`timescale 1ns/1ps


module paddle_ctrl (clk, rst_n, frame_tick, play, init,
                    btn_up, btn_down, speed, paddle_y);

input        clk, rst_n;
input        frame_tick;     // 프레임마다 1클럭 펄스
input        play;           // PLAY 상태이고 pause 아님
input        init;           // 게임 시작 순간 펄스
input        btn_up, btn_down;
input  [3:0] speed;          // 프레임당 이동 픽셀 (CONFIG[11:8])
output [9:0] paddle_y;       // 패들 위쪽 y

wire         clk, rst_n, frame_tick, play, init, btn_up, btn_down;
wire   [3:0] speed;
reg    [9:0] paddle_y;

localparam [9:0] Y_INIT = 10'd208;    // (480 - 64) / 2
localparam [9:0] Y_MAX  = 10'd416;    // 480 - 패들 높이 64

wire       move_up   = frame_tick && play && btn_up   && !btn_down;
wire       move_down = frame_tick && play && btn_down && !btn_up;
wire [9:0] step      = {6'd0, speed};
wire       can_up    = (paddle_y >= step);            // 0 밑으로 안 내려감
wire       can_down  = (paddle_y + step <= Y_MAX);    // 416 위로 안 올라감

// ---- 다음 위치 (조합) : 기본값 = 그대로 ----
reg [9:0] paddle_y_next;

always @(*) begin
        paddle_y_next = paddle_y;
        if (move_up   &&  can_up)    paddle_y_next = paddle_y - step;
        if (move_up   && !can_up)    paddle_y_next = 10'd0;
        if (move_down &&  can_down)  paddle_y_next = paddle_y + step;
        if (move_down && !can_down)  paddle_y_next = Y_MAX;
end

// ---- 위치 저장 (FF) ----
always @(posedge clk or negedge rst_n) begin
        if (!rst_n)     paddle_y <= Y_INIT;
        else if (init)  paddle_y <= Y_INIT;
        else            paddle_y <= paddle_y_next;
end

endmodule
