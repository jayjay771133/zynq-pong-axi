//==============================================================
// score_bcd : 화면 표시용 점수 (십의 자리, 일의 자리) (25MHz 도메인)
//   - score_counter(2진수)와 같은 hit / clear를 받아 10진수로 따로 셈
//   - 2진수를 10으로 나누는 회로(나눗셈기)는 크고 느려서,
//     처음부터 자리별로 세는 BCD 카운터를 씀
//   - 99에서 멈춤 (화면은 두 자리)
//==============================================================
`timescale 1ns/1ps

module score_bcd (clk, rst_n, clear, hit, tens, ones);

input        clk, rst_n;
input        clear;          // 게임 시작 (init)
input        hit;            // 패들에 맞음 (1클럭 펄스)
output [3:0] tens, ones;     // 0~9

wire         clk, rst_n, clear, hit;
reg    [3:0] tens, ones;

wire at_max    = (tens == 4'd9) && (ones == 4'd9);   // 99
wire ones_wrap = (ones == 4'd9);                     // 9 다음은 0 + 십의 자리 올림
wire count     = hit && !at_max;

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)                   ones <= 4'd0;
        else if (clear)               ones <= 4'd0;
        else if (count && ones_wrap)  ones <= 4'd0;
        else if (count)               ones <= ones + 4'd1;
end

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)                   tens <= 4'd0;
        else if (clear)               tens <= 4'd0;
        else if (count && ones_wrap)  tens <= tens + 4'd1;
end

endmodule
