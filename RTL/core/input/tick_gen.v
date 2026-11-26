//==============================================================
// tick_gen : 게임 박자 (25MHz 도메인)
//   - TICK_MAX 클럭마다 1클럭짜리 frame_tick 펄스
//   - 25MHz / 420000 = 약 59.5Hz (16.8ms마다 1번)
//   - 클럭을 새로 만들지 않고 enable 펄스로 씀 (클럭 도메인 하나 유지)

`timescale 1ns/1ps

module tick_gen (
clk,
rst_n,
frame_tick);

parameter TICK_MAX = 420000;            // 한 바퀴 클럭 수 (19비트 안에 들어가야 함)

input  clk, rst_n;
output frame_tick;

wire   clk, rst_n;
wire   frame_tick;
reg    [18:0] cnt;                      // 0 ~ TICK_MAX-1
wire   cnt_end; 

assign cnt_end = (cnt == TICK_MAX - 1) ? 1'b1 : 1'b0;

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 0)        cnt <= 19'd0;
	else if (cnt_end == 1'b1)  cnt <= 19'd0;
        else               cnt <= cnt + 19'd1;
end

assign frame_tick = cnt_end;

endmodule
