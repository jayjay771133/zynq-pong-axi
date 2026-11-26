//==============================================================
// game_renderer : 픽셀 색 결정 (25MHz 도메인)
//   - test_mode = 1 : Color Bar (80픽셀씩 8색)
//   - test_mode = 0 : 게임 화면 (검은 배경, 흰 패들, 흰 공, 위쪽 가운데 점수 2자리)
//   - 색을 FF에 한 번 넣으므로 sync / de도 1클럭 늦춰서 맞춤
//==============================================================
`timescale 1ns/1ps


module game_renderer (clk, rst_n, x, y, active, hsync_in, vsync_in, test_mode,
                      paddle_y, ball_x, ball_y, score_tens, score_ones,
                      r, g, b, hsync, vsync, de);

input        clk, rst_n;
input  [9:0] x, y;           // 지금 그리는 픽셀 위치 (video_timing)
input        active;         // 보이는 영역
input        hsync_in, vsync_in;
input        test_mode;
input  [9:0] paddle_y;       // 패들 위쪽 y
input  [9:0] ball_x, ball_y; // 공 왼쪽 위 좌표
input  [3:0] score_tens;     // 점수 십의 자리 (score_bcd)
input  [3:0] score_ones;     // 점수 일의 자리
output [7:0] r, g, b;
output       hsync, vsync, de;

wire         clk, rst_n, active, hsync_in, vsync_in, test_mode;
wire   [9:0] x, y, paddle_y, ball_x, ball_y;
wire   [3:0] score_tens, score_ones;
reg    [7:0] r, g, b;
reg          hsync, vsync, de;

localparam [23:0] WHITE   = 24'hFFFFFF;
localparam [23:0] YELLOW  = 24'hFFFF00;
localparam [23:0] CYAN    = 24'h00FFFF;
localparam [23:0] GREEN   = 24'h00FF00;
localparam [23:0] MAGENTA = 24'hFF00FF;
localparam [23:0] RED     = 24'hFF0000;
localparam [23:0] BLUE    = 24'h0000FF;
localparam [23:0] BLACK   = 24'h000000;

localparam [9:0] PADDLE_X  = 10'd16;
localparam [9:0] PADDLE_W  = 10'd8;
localparam [9:0] PADDLE_H  = 10'd64;
localparam [9:0] BALL_SIZE = 10'd8;

//==============================================================
// 1) Color Bar (조합)
//==============================================================
reg [23:0] bar;

always @(*) begin
        if      (x < 10'd80)  bar = WHITE;
        else if (x < 10'd160) bar = YELLOW;
        else if (x < 10'd240) bar = CYAN;
        else if (x < 10'd320) bar = GREEN;
        else if (x < 10'd400) bar = MAGENTA;
        else if (x < 10'd480) bar = RED;
        else if (x < 10'd560) bar = BLUE;
        else                  bar = BLACK;
end

//==============================================================
// 2) 게임 화면 (조합)
//==============================================================
wire paddle_col = (x >= PADDLE_X) && (x < PADDLE_X + PADDLE_W);
wire paddle_row = (y >= paddle_y) && (y < paddle_y + PADDLE_H);
wire ball_col   = (x >= ball_x)   && (x < ball_x + BALL_SIZE);
wire ball_row   = (y >= ball_y)   && (y < ball_y + BALL_SIZE);

wire in_paddle  = paddle_col && paddle_row;
wire in_ball    = ball_col   && ball_row;

// ---- 점수 : 화면 위쪽 가운데, 숫자 2개 (24 x 40, 사이 16픽셀) ----
wire in_tens, in_ones;

digit_draw #(.X0(10'd288), .Y0(10'd16)) u_tens (.x(x), .y(y), .digit(score_tens), .on(in_tens));
digit_draw #(.X0(10'd328), .Y0(10'd16)) u_ones (.x(x), .y(y), .digit(score_ones), .on(in_ones));

wire in_score = in_tens || in_ones;

wire [23:0] game_pix = (in_paddle || in_ball || in_score) ? WHITE : BLACK;
wire [23:0] pix      = test_mode ? bar : game_pix;

//==============================================================
// 3) 출력 FF : 색과 sync / de를 같은 클럭에 내보냄
//==============================================================
always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
                r     <= 8'd0;
                g     <= 8'd0;
                b     <= 8'd0;
                hsync <= 1'b1;
                vsync <= 1'b1;
                de    <= 1'b0;
        end
        else begin
                {r, g, b} <= active ? pix : BLACK;
                hsync     <= hsync_in;
                vsync     <= vsync_in;
                de        <= active;
        end
end

endmodule
