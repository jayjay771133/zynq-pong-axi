//==============================================================
// pong_ip : Block Design에 들어가는 커스텀 IP 껍데기
//   s_axi_*  : 100MHz, Interconnect의 M00_AXI와 연결
//   pix_*    : 25MHz, Clocking Wizard / Reset 25M과 연결
//   vid_*    : rgb2dvi로
//==============================================================
`timescale 1ns/1ps

module pong_ip (s_axi_aclk, s_axi_aresetn,
                s_axi_awaddr, s_axi_awprot, s_axi_awvalid, s_axi_awready,
                s_axi_wdata, s_axi_wstrb, s_axi_wvalid, s_axi_wready,
                s_axi_bresp, s_axi_bvalid, s_axi_bready,
                s_axi_araddr, s_axi_arprot, s_axi_arvalid, s_axi_arready,
                s_axi_rdata, s_axi_rresp, s_axi_rvalid, s_axi_rready,
                pix_clk, pix_rst_n, btn,
                vid_pData, vid_pHSync, vid_pVSync, vid_pVDE);

parameter [31:0] BUILD_ID = 32'h0000_0000;

input         s_axi_aclk, s_axi_aresetn;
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
input         pix_clk, pix_rst_n;
input  [2:0]  btn;
output [23:0] vid_pData;
output        vid_pHSync, vid_pVSync, vid_pVDE;

wire          s_axi_aclk, s_axi_aresetn;
wire   [4:0]  s_axi_awaddr, s_axi_araddr;
wire   [2:0]  s_axi_awprot, s_axi_arprot;
wire          s_axi_awvalid, s_axi_awready, s_axi_wvalid, s_axi_wready;
wire   [31:0] s_axi_wdata, s_axi_rdata;
wire   [3:0]  s_axi_wstrb;
wire   [1:0]  s_axi_bresp, s_axi_rresp;
wire          s_axi_bvalid, s_axi_bready, s_axi_arvalid, s_axi_arready;
wire          s_axi_rvalid, s_axi_rready;
wire          pix_clk, pix_rst_n;
wire   [2:0]  btn;
wire   [23:0] vid_pData;
wire          vid_pHSync, vid_pVSync, vid_pVDE;

// ---- 두 도메인 사이 일반 wire (CDC 경계) ----
wire        ctrl_start, ctrl_pause, ctrl_soft_reset, ctrl_test_mode;   // 100 -> 25
wire [3:0]  cfg_data;                                                  // 100 -> 25
wire        cfg_toggle;                                                // 100 -> 25
wire [17:0] status_data;                                               // 25 -> 100
wire        status_toggle;                                             // 25 -> 100
wire [7:0]  r, g, b;

axi_lite_slave #(.BUILD_ID(BUILD_ID)) u_axi (
        .s_axi_aclk(s_axi_aclk), .s_axi_aresetn(s_axi_aresetn),
        .s_axi_awaddr(s_axi_awaddr), .s_axi_awprot(s_axi_awprot),
        .s_axi_awvalid(s_axi_awvalid), .s_axi_awready(s_axi_awready),
        .s_axi_wdata(s_axi_wdata), .s_axi_wstrb(s_axi_wstrb),
        .s_axi_wvalid(s_axi_wvalid), .s_axi_wready(s_axi_wready),
        .s_axi_bresp(s_axi_bresp), .s_axi_bvalid(s_axi_bvalid), .s_axi_bready(s_axi_bready),
        .s_axi_araddr(s_axi_araddr), .s_axi_arprot(s_axi_arprot),
        .s_axi_arvalid(s_axi_arvalid), .s_axi_arready(s_axi_arready),
        .s_axi_rdata(s_axi_rdata), .s_axi_rresp(s_axi_rresp),
        .s_axi_rvalid(s_axi_rvalid), .s_axi_rready(s_axi_rready),
        .ctrl_start(ctrl_start), .ctrl_pause(ctrl_pause),
        .ctrl_soft_reset(ctrl_soft_reset), .ctrl_test_mode(ctrl_test_mode),
        .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
        .status_data(status_data), .status_toggle(status_toggle));

game_core_top u_core (
        .clk(pix_clk), .rst_n(pix_rst_n), .btn(btn),
        .axi_start(ctrl_start), .axi_pause(ctrl_pause),
        .axi_soft_reset(ctrl_soft_reset), .axi_test_mode(ctrl_test_mode),
        .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
        .vid_r(r), .vid_g(g), .vid_b(b),
        .vid_hsync(vid_pHSync), .vid_vsync(vid_pVSync), .vid_de(vid_pVDE),
        .status_data(status_data), .status_toggle(status_toggle));

assign vid_pData = {r, b, g};   // Digilent rgb2dvi 순서 : R, B, G (색이 바뀌면 이 줄 수정)

endmodule
