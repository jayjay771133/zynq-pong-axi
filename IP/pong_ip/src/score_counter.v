//==============================================================
// score_counter : 점수 (2진수, CPU가 SCORE 레지스터로 읽음)
//   clear가 hit보다 우선
//==============================================================
`timescale 1ns/1ps

module score_counter (clk, rst_n, clear, hit, score);

input         clk, rst_n;
input         clear;          // 게임 시작 (init)
input         hit;            // 패들에 맞음 (1클럭 펄스)
output [15:0] score;

wire          clk, rst_n, clear, hit;
reg    [15:0] score;

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)      score <= 16'd0;
        else if (clear)  score <= 16'd0;
        else if (hit)    score <= score + 16'd1;
end

endmodule
