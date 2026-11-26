//==============================================================
// cfg_sync : 속도 설정 받기 (100MHz -> 25MHz, 여러 비트 CDC)
//   - cfg_data   : {paddle_level[1:0], ball_level[1:0]}, 100MHz 쪽에서 고정된 값
//   - cfg_toggle : 100MHz 쪽에서 CONFIG를 쓸 때마다 뒤집힘
//   - toggle 1비트만 3단 FF로 받고, 뒤집힌 순간(cfg_new) cfg_data를 한 번에 저장
//     (4비트를 각각 2-FF로 받으면 비트마다 도착이 달라 값이 섞일 수 있음)
//   - 단계 -> 픽셀 속도 : 0 -> 1, 1 -> 5, 2 -> 10, 3 -> 5 (예약)
//   - 리셋값 : 둘 다 보통 (5)
//
//   cfg_toggle ──→ [tog_1] ──→ [tog_2] ──→ [tog_prev]
//                                 │            │
//                                 └──── != ────┘ = cfg_new
//                                       │
//   cfg_data   ─────────────────→ [cfg_q] ──→ 단계 -> 속도 ──→ ball_speed
//                                                         └─→ paddle_speed
//==============================================================
`timescale 1ns/1ps

module cfg_sync (clk, rst_n, cfg_data, cfg_toggle, ball_speed, paddle_speed);

input        clk;
input        rst_n;
input  [3:0] cfg_data;
input        cfg_toggle;
output [3:0] ball_speed;
output [3:0] paddle_speed;

wire         clk;
wire         rst_n;
wire   [3:0] cfg_data;
wire         cfg_toggle;
reg    [3:0] ball_speed;
reg    [3:0] paddle_speed;

reg          tog_1;
reg          tog_2;
reg          tog_prev;
reg    [3:0] cfg_q;
wire         cfg_new;
wire   [1:0] ball_level;
wire   [1:0] paddle_level;

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0) begin
                tog_1    <= 1'b0;
                tog_2    <= 1'b0;
                tog_prev <= 1'b0;
        end
        else begin
                tog_1    <= cfg_toggle;
                tog_2    <= tog_1;
                tog_prev <= tog_2;
        end
end

assign cfg_new = (tog_2 != tog_prev) ? 1'b1 : 1'b0;

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0)          cfg_q <= 4'b0101;
        else if (cfg_new == 1'b1)   cfg_q <= cfg_data;
end

assign ball_level   = cfg_q[1:0];
assign paddle_level = cfg_q[3:2];

always @(*) begin
        case (ball_level)
                2'd0:    ball_speed = 4'd1;
                2'd1:    ball_speed = 4'd5;
                2'd2:    ball_speed = 4'd10;
                default: ball_speed = 4'd5;
        endcase
end

always @(*) begin
        case (paddle_level)
                2'd0:    paddle_speed = 4'd1;
                2'd1:    paddle_speed = 4'd5;
                2'd2:    paddle_speed = 4'd10;
                default: paddle_speed = 4'd5;
        endcase
end

endmodule
