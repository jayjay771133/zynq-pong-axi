//==============================================================
// axi_lite_slave : Pong IP의 AXI4-Lite 레지스터 블록 (100MHz 도메인)
//
//   레지스터 맵 (오프셋)
//     0x00 CTRL     R/W  [0] start      : 1 쓰면 시작 펄스
//                        [1] pause      : 1이면 일시정지 (레벨)
//                        [2] soft_reset : 1 쓰면 OVER로 펄스
//     0x04 STATUS   R    [1:0] state (0 OVER, 1 PLAY)
//     0x08 SCORE    R    [15:0] score
//     0x0C ID       R    32'h504F4E47 ("PONG")
//     0x10 BUILD_ID R    Git 커밋 해시 (빌드 때 parameter로 주입)
//     0x14 CONFIG   R/W  [1:0] ball_level    0 느림(1) 1 보통(5) 2 빠름(10), 3 예약(5)
//                        [3:2] paddle_level  위와 같음. 기본값 둘 다 1 (보통)
//     0x18 POS      R    [9:0] ball_x, [19:10] ball_y, [29:20] paddle_y
//                        (같은 프레임의 좌표 3개를 한 번에 읽음)
//
//   구조
//     1) 핸드셰이크     : 채널마다 VALID && READY 인 클럭에 전송
//     2) AW, W, AR      : 슬레이브가 READY를 만들고, 전송 순간 주소/데이터 저장
//                         AW와 W가 둘 다 모이면 쓰기 (순서 상관없음)
//     3) B, R           : 슬레이브가 VALID를 만들고, 마스터가 가져가면 내림
//     4) 레지스터       : CTRL, CONFIG 쓰기 / 주소별 읽기 MUX (case)
//     5) CDC            : 100MHz -> 25MHz (start, soft_reset 16클럭 펄스, CONFIG toggle)
//                         25MHz -> 100MHz (status toggle 3단 FF 후 한 번에 저장)
//==============================================================
`timescale 1ns/1ps

module axi_lite_slave (s_axi_aclk, s_axi_aresetn,
                       s_axi_awaddr, s_axi_awprot, s_axi_awvalid, s_axi_awready,
                       s_axi_wdata, s_axi_wstrb, s_axi_wvalid, s_axi_wready,
                       s_axi_bresp, s_axi_bvalid, s_axi_bready,
                       s_axi_araddr, s_axi_arprot, s_axi_arvalid, s_axi_arready,
                       s_axi_rdata, s_axi_rresp, s_axi_rvalid, s_axi_rready,
                       ctrl_start, ctrl_pause, ctrl_soft_reset,
                       cfg_data, cfg_toggle,
                       status_data, status_toggle);

parameter [31:0] BUILD_ID = 32'h0000_0000;

input         s_axi_aclk;
input         s_axi_aresetn;
input  [4:0]  s_axi_awaddr;
input  [2:0]  s_axi_awprot;
input         s_axi_awvalid;
output        s_axi_awready;
input  [31:0] s_axi_wdata;
input  [3:0]  s_axi_wstrb;
input         s_axi_wvalid;
output        s_axi_wready;
output [1:0]  s_axi_bresp;
output        s_axi_bvalid;
input         s_axi_bready;
input  [4:0]  s_axi_araddr;
input  [2:0]  s_axi_arprot;
input         s_axi_arvalid;
output        s_axi_arready;
output [31:0] s_axi_rdata;
output [1:0]  s_axi_rresp;
output        s_axi_rvalid;
input         s_axi_rready;
output        ctrl_start;
output        ctrl_pause;
output        ctrl_soft_reset;
output [3:0]  cfg_data;
output        cfg_toggle;
input  [47:0] status_data;
input         status_toggle;

wire          s_axi_aclk;
wire          s_axi_aresetn;
wire   [4:0]  s_axi_awaddr;
wire   [2:0]  s_axi_awprot;
wire          s_axi_awvalid;
wire          s_axi_awready;
wire   [31:0] s_axi_wdata;
wire   [3:0]  s_axi_wstrb;
wire          s_axi_wvalid;
wire          s_axi_wready;
wire   [1:0]  s_axi_bresp;
reg           s_axi_bvalid;
wire          s_axi_bready;
wire   [4:0]  s_axi_araddr;
wire   [2:0]  s_axi_arprot;
wire          s_axi_arvalid;
wire          s_axi_arready;
reg    [31:0] s_axi_rdata;
wire   [1:0]  s_axi_rresp;
reg           s_axi_rvalid;
wire          s_axi_rready;
wire          ctrl_start;
reg           ctrl_pause;
wire          ctrl_soft_reset;
wire   [3:0]  cfg_data;
reg           cfg_toggle;
wire   [47:0] status_data;
wire          status_toggle;

localparam [31:0] ID           = 32'h504F_4E47;
localparam [1:0]  RESP_OK      = 2'b00;
localparam [1:0]  LEVEL_NORMAL = 2'd1;

localparam [2:0]  REG_CTRL     = 3'd0;
localparam [2:0]  REG_STATUS   = 3'd1;
localparam [2:0]  REG_SCORE    = 3'd2;
localparam [2:0]  REG_ID       = 3'd3;
localparam [2:0]  REG_BUILD_ID = 3'd4;
localparam [2:0]  REG_CONFIG   = 3'd5;
localparam [2:0]  REG_POS      = 3'd6;

reg           aw_got;
reg           w_got;
reg    [4:0]  wr_addr;
reg    [31:0] wr_data;
reg    [3:0]  wr_strb;

wire          aw_hs;
wire          w_hs;
wire          b_hs;
wire          ar_hs;
wire          r_hs;
wire          do_write;

wire          wr_ctrl;
wire          wr_cfg;
reg    [3:0]  start_cnt;
reg    [3:0]  srst_cnt;
reg    [1:0]  cfg_ball;
reg    [1:0]  cfg_paddle;
reg    [31:0] rd_mux;

reg           tog_1;
reg           tog_2;
reg           tog_prev;
wire          status_new;
reg    [47:0] status_q;

assign aw_hs    = (s_axi_awvalid == 1'b1 && s_axi_awready == 1'b1) ? 1'b1 : 1'b0;
assign w_hs     = (s_axi_wvalid  == 1'b1 && s_axi_wready  == 1'b1) ? 1'b1 : 1'b0;
assign b_hs     = (s_axi_bvalid  == 1'b1 && s_axi_bready  == 1'b1) ? 1'b1 : 1'b0;
assign ar_hs    = (s_axi_arvalid == 1'b1 && s_axi_arready == 1'b1) ? 1'b1 : 1'b0;
assign r_hs     = (s_axi_rvalid  == 1'b1 && s_axi_rready  == 1'b1) ? 1'b1 : 1'b0;
assign do_write = (aw_got == 1'b1 && w_got == 1'b1 && s_axi_bvalid == 1'b0) ? 1'b1 : 1'b0;

assign s_axi_awready = (aw_got == 1'b0 && s_axi_bvalid == 1'b0) ? 1'b1 : 1'b0;
assign s_axi_wready  = (w_got  == 1'b0 && s_axi_bvalid == 1'b0) ? 1'b1 : 1'b0;
assign s_axi_arready = (s_axi_rvalid == 1'b0) ? 1'b1 : 1'b0;
assign s_axi_bresp   = RESP_OK;
assign s_axi_rresp   = RESP_OK;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0) begin
                aw_got  <= 1'b0;
                wr_addr <= 5'd0;
        end
        else if (aw_hs == 1'b1) begin
                aw_got  <= 1'b1;
                wr_addr <= s_axi_awaddr;
        end
        else if (do_write == 1'b1) begin
                aw_got  <= 1'b0;
        end
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0) begin
                w_got   <= 1'b0;
                wr_data <= 32'd0;
                wr_strb <= 4'd0;
        end
        else if (w_hs == 1'b1) begin
                w_got   <= 1'b1;
                wr_data <= s_axi_wdata;
                wr_strb <= s_axi_wstrb;
        end
        else if (do_write == 1'b1) begin
                w_got   <= 1'b0;
        end
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0)    s_axi_bvalid <= 1'b0;
        else if (do_write == 1'b1)    s_axi_bvalid <= 1'b1;
        else if (b_hs == 1'b1)        s_axi_bvalid <= 1'b0;
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0)    s_axi_rvalid <= 1'b0;
        else if (ar_hs == 1'b1)       s_axi_rvalid <= 1'b1;
        else if (r_hs == 1'b1)        s_axi_rvalid <= 1'b0;
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0)    s_axi_rdata <= 32'd0;
        else if (ar_hs == 1'b1)       s_axi_rdata <= rd_mux;
end

assign wr_ctrl = (do_write == 1'b1 && wr_addr[4:2] == REG_CTRL   && wr_strb[0] == 1'b1) ? 1'b1 : 1'b0;
assign wr_cfg  = (do_write == 1'b1 && wr_addr[4:2] == REG_CONFIG && wr_strb[0] == 1'b1) ? 1'b1 : 1'b0;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0)    ctrl_pause <= 1'b0;
        else if (wr_ctrl == 1'b1)     ctrl_pause <= wr_data[1];
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0)                       start_cnt <= 4'd0;
        else if (wr_ctrl == 1'b1 && wr_data[0] == 1'b1)  start_cnt <= 4'd15;
        else if (start_cnt != 4'd0)                      start_cnt <= start_cnt - 4'd1;
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0)                       srst_cnt <= 4'd0;
        else if (wr_ctrl == 1'b1 && wr_data[2] == 1'b1)  srst_cnt <= 4'd15;
        else if (srst_cnt != 4'd0)                       srst_cnt <= srst_cnt - 4'd1;
end

assign ctrl_start      = (start_cnt != 4'd0) ? 1'b1 : 1'b0;
assign ctrl_soft_reset = (srst_cnt  != 4'd0) ? 1'b1 : 1'b0;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0) begin
                cfg_ball   <= LEVEL_NORMAL;
                cfg_paddle <= LEVEL_NORMAL;
                cfg_toggle <= 1'b0;
        end
        else if (wr_cfg == 1'b1) begin
                cfg_ball   <= wr_data[1:0];
                cfg_paddle <= wr_data[3:2];
                cfg_toggle <= ~cfg_toggle;
        end
end

assign cfg_data = {cfg_paddle, cfg_ball};

always @(*) begin
        case (s_axi_araddr[4:2])
                REG_CTRL:     rd_mux = {30'd0, ctrl_pause, 1'b0};
                REG_STATUS:   rd_mux = {30'd0, status_q[17:16]};
                REG_SCORE:    rd_mux = {16'd0, status_q[15:0]};
                REG_ID:       rd_mux = ID;
                REG_BUILD_ID: rd_mux = BUILD_ID;
                REG_CONFIG:   rd_mux = {28'd0, cfg_paddle, cfg_ball};
                REG_POS:      rd_mux = {2'd0, status_q[47:38], status_q[37:28], status_q[27:18]};
                default:      rd_mux = 32'd0;
        endcase
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0) begin
                tog_1    <= 1'b0;
                tog_2    <= 1'b0;
                tog_prev <= 1'b0;
        end
        else begin
                tog_1    <= status_toggle;
                tog_2    <= tog_1;
                tog_prev <= tog_2;
        end
end

assign status_new = (tog_2 != tog_prev) ? 1'b1 : 1'b0;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (s_axi_aresetn == 1'b0)    status_q <= 48'd0;
        else if (status_new == 1'b1)  status_q <= status_data;
end

endmodule
