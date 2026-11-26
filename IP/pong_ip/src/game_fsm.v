//==============================================================
// game_fsm : 게임 상태 OVER / PLAY (25MHz 도메인)
//   - state : 0 OVER (종료 · 시작 대기), 1 PLAY (진행)
//   - 리셋하면 OVER. start -> PLAY. 놓치거나(miss) 99점(win) -> OVER
//   - play  : PLAY 상태이고 pause가 아님 -> 공·패들이 움직임
//   - init  : 1클럭 펄스. 공·패들 처음 위치, 점수 0
//             (OVER에서 시작할 때, 또는 soft_reset 때)
//==============================================================
`timescale 1ns/1ps

module game_fsm (clk, rst_n, start, pause, soft_reset, miss, win, state, play, init);

input        clk, rst_n;
input        start;          // 버튼 또는 CPU 시작 (1클럭 펄스)
input        pause;          // 레벨
input        soft_reset;     // 1클럭 펄스
input        miss;           // 공을 놓침
input        win;            // 점수 99
output [1:0] state;
output       play, init;

wire         clk, rst_n, start, pause, soft_reset, miss, win;
reg    [1:0] state;
wire         play, init;

localparam [1:0] OVER = 2'd0;
localparam [1:0] PLAY = 2'd1;

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)           state <= OVER;
        else if (soft_reset)  state <= OVER;
        else case (state)
                OVER:    if (start)        state <= PLAY;
                PLAY:    if (miss || win)  state <= OVER;
                default:                   state <= OVER;
        endcase
end

wire start_game = start && (state == OVER);

assign init = soft_reset || start_game;
assign play = (state == PLAY) && !pause;

endmodule
