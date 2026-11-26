//==============================================================
// game_fsm : 게임 상태 OVER / PLAY (25MHz 도메인, 제어부)
//   - state : 0 OVER (종료, 시작 대기), 1 PLAY (진행)
//   - 리셋하면 OVER. start -> PLAY. 놓치거나(miss) 99점(win) -> OVER
//   - soft_reset이 오면 어떤 상태든 OVER (가장 우선)
//   - play : PLAY이고 pause가 아닐 때 1 -> 공, 패들이 움직임
//   - init : 1클럭 펄스. 공, 패들 처음 위치, 점수 0
//            (OVER에서 시작할 때, 또는 soft_reset 때)
//
//            start
//     OVER ─────────→ PLAY
//      ▲                │
//      └──── miss, win ─┘
//==============================================================
`timescale 1ns/1ps

module game_fsm (clk, rst_n, start, pause, soft_reset, miss, win, state, play, init);

input        clk;
input        rst_n;
input        start;
input        pause;
input        soft_reset;
input        miss;
input        win;
output [1:0] state;
output       play;
output       init;

wire         clk;
wire         rst_n;
wire         start;
wire         pause;
wire         soft_reset;
wire         miss;
wire         win;
reg    [1:0] state;
wire         play;
wire         init;

localparam [1:0] OVER = 2'd0;
localparam [1:0] PLAY = 2'd1;

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0)              state <= OVER;
        else if (soft_reset == 1'b1)    state <= OVER;
        else begin
                case (state)
                        OVER:    if (start == 1'b1)                  state <= PLAY;
                        PLAY:    if (miss == 1'b1 || win == 1'b1)    state <= OVER;
                        default:                                     state <= OVER;
                endcase
        end
end

assign play = (state == PLAY && pause == 1'b0) ? 1'b1 : 1'b0;
assign init = (soft_reset == 1'b1 || (start == 1'b1 && state == OVER)) ? 1'b1 : 1'b0;

endmodule
