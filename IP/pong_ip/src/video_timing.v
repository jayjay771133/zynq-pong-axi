//==============================================================
// video_timing : 640x480 @ 60Hz 타이밍 (25MHz)
//   가로 : 보임 640 + front 16 + sync 96 + back 48 = 800
//   세로 : 보임 480 + front 10 + sync 2  + back 33 = 525
//   hsync / vsync는 active low
//   frame_tick : 보이는 영역이 끝난 순간 1클럭 (게임이 한 칸 움직이는 시점)
//==============================================================
`timescale 1ns/1ps

module video_timing (clk, rst_n, x, y, active, hsync, vsync, frame_tick);

input        clk, rst_n;
output [9:0] x, y;
output       active, hsync, vsync, frame_tick;

wire         clk, rst_n;
reg    [9:0] x, y;
reg          active, hsync, vsync, frame_tick;

localparam [9:0] H_ACTIVE = 10'd640;
localparam [9:0] H_FRONT  = 10'd16;
localparam [9:0] H_SYNC   = 10'd96;
localparam [9:0] H_TOTAL  = 10'd800;
localparam [9:0] V_ACTIVE = 10'd480;
localparam [9:0] V_FRONT  = 10'd10;
localparam [9:0] V_SYNC   = 10'd2;
localparam [9:0] V_TOTAL  = 10'd525;

//==============================================================
// 1) 카운터
//==============================================================
reg  [9:0] hcnt, vcnt;
wire       h_end = (hcnt == H_TOTAL - 10'd1);
wire       v_end = (vcnt == V_TOTAL - 10'd1);

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)      hcnt <= 10'd0;
        else if (h_end)  hcnt <= 10'd0;
        else             hcnt <= hcnt + 10'd1;
end

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)              vcnt <= 10'd0;
        else if (h_end && v_end) vcnt <= 10'd0;
        else if (h_end)          vcnt <= vcnt + 10'd1;
end

//==============================================================
// 2) 출력 (FF로 한 번 맞춤)
//==============================================================
wire in_hsync = (hcnt >= H_ACTIVE + H_FRONT) && (hcnt < H_ACTIVE + H_FRONT + H_SYNC);
wire in_vsync = (vcnt >= V_ACTIVE + V_FRONT) && (vcnt < V_ACTIVE + V_FRONT + V_SYNC);

always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
                x          <= 10'd0;
                y          <= 10'd0;
                active     <= 1'b0;
                hsync      <= 1'b1;
                vsync      <= 1'b1;
                frame_tick <= 1'b0;
        end
        else begin
                x          <= hcnt;
                y          <= vcnt;
                active     <= (hcnt < H_ACTIVE) && (vcnt < V_ACTIVE);
                hsync      <= ~in_hsync;
                vsync      <= ~in_vsync;
                frame_tick <= (hcnt == 10'd0) && (vcnt == V_ACTIVE);
        end
end

endmodule
