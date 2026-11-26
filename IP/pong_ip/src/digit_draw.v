//==============================================================
// digit_draw : 숫자 하나를 7-segment 모양으로 그림 (조합 로직)
//   - (X0, Y0)부터 가로 24 x 세로 40 칸 안에 그림
//   - 지금 픽셀 (x, y)가 켜져야 하면 on = 1
//
//        aaaa          a : 위        d : 아래      g : 가운데
//       f    b         b : 오른쪽 위  c : 오른쪽 아래
//       f    b         f : 왼쪽 위    e : 왼쪽 아래
//        gggg
//       e    c
//       e    c
//        dddd
//==============================================================
`timescale 1ns/1ps

module digit_draw (x, y, digit, on);

parameter [9:0] X0 = 10'd0;    // 숫자 왼쪽 위 x
parameter [9:0] Y0 = 10'd0;    // 숫자 왼쪽 위 y

input  [9:0] x, y;
input  [3:0] digit;            // 0~9
output       on;

wire   [9:0] x, y;
wire   [3:0] digit;
wire         on;

localparam [9:0] W = 10'd24;   // 숫자 폭
localparam [9:0] H = 10'd40;   // 숫자 높이
localparam [9:0] T = 10'd4;    // 막대 두께

// ---- 숫자 칸 안의 상대 좌표 ----
wire       in_box = (x >= X0) && (x < X0 + W) && (y >= Y0) && (y < Y0 + H);
wire [9:0] dx     = x - X0;
wire [9:0] dy     = y - Y0;

// ---- 막대 7개 위치 ----
wire left   = (dx < T);
wire right  = (dx >= W - T);
wire upper  = (dy < H / 2);
wire lower  = (dy >= H / 2);

wire seg_a = (dy < T);
wire seg_d = (dy >= H - T);
wire seg_g = (dy >= H / 2 - T / 2) && (dy < H / 2 + T / 2);
wire seg_b = right && upper;
wire seg_c = right && lower;
wire seg_e = left  && lower;
wire seg_f = left  && upper;

// ---- 숫자별로 켤 막대 : {a, b, c, d, e, f, g} ----
reg [6:0] pattern;

always @(*) begin
        case (digit)
                4'd0:    pattern = 7'b1111110;
                4'd1:    pattern = 7'b0110000;
                4'd2:    pattern = 7'b1101101;
                4'd3:    pattern = 7'b1111001;
                4'd4:    pattern = 7'b0110011;
                4'd5:    pattern = 7'b1011011;
                4'd6:    pattern = 7'b1011111;
                4'd7:    pattern = 7'b1110000;
                4'd8:    pattern = 7'b1111111;
                4'd9:    pattern = 7'b1111011;
                default: pattern = 7'b0000000;
        endcase
end

wire lit = (pattern[6] && seg_a) || (pattern[5] && seg_b) || (pattern[4] && seg_c) ||
           (pattern[3] && seg_d) || (pattern[2] && seg_e) || (pattern[1] && seg_f) ||
           (pattern[0] && seg_g);

assign on = in_box && lit;

endmodule
