//==============================================================
// pong_ip : Block Design에 들어가는 커스텀 IP 껍데기 (연결만)
//   s_axi_*  : 100MHz, SmartConnect의 M00_AXI와 연결
//   pix_*    : 25MHz, Clocking Wizard / proc_sys_reset 25MHz와 연결
//   btn      : 보드 버튼 3개 ([0] 위, [1] 아래, [2] 시작)
//   * HDMI 출력 없음. 게임 상태는 PS가 AXI로 읽어서 UART로 PC에 보냄
//
//   PS ─AXI─→ axi_lite_slave (100MHz) ←─ CDC ─→ game_core_top (25MHz) ←─ btn
//==============================================================
`timescale 1ns/1ps

module pong_ip (s_axi_aclk, s_axi_aresetn,
                s_axi_awaddr, s_axi_awprot, s_axi_awvalid, s_axi_awready,
                s_axi_wdata, s_axi_wstrb, s_axi_wvalid, s_axi_wready,
                s_axi_bresp, s_axi_bvalid, s_axi_bready,
                s_axi_araddr, s_axi_arprot, s_axi_arvalid, s_axi_arready,
                s_axi_rdata, s_axi_rresp, s_axi_rvalid, s_axi_rready,
                pix_clk, pix_rst_n, btn);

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
input         pix_clk;
input         pix_rst_n;
input  [2:0]  btn;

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
wire          s_axi_bvalid;
wire          s_axi_bready;
wire   [4:0]  s_axi_araddr;
wire   [2:0]  s_axi_arprot;
wire          s_axi_arvalid;
wire          s_axi_arready;
wire   [31:0] s_axi_rdata;
wire   [1:0]  s_axi_rresp;
wire          s_axi_rvalid;
wire          s_axi_rready;
wire          pix_clk;
wire          pix_rst_n;
wire   [2:0]  btn;

wire          ctrl_start;
wire          ctrl_pause;
wire          ctrl_soft_reset;
wire   [3:0]  cfg_data;
wire          cfg_toggle;
wire   [47:0] status_data;
wire          status_toggle;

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
        .ctrl_start(ctrl_start), .ctrl_pause(ctrl_pause), .ctrl_soft_reset(ctrl_soft_reset),
        .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
        .status_data(status_data), .status_toggle(status_toggle));

game_core_top u_core (
        .clk(pix_clk), .rst_n(pix_rst_n), .btn(btn),
        .axi_start(ctrl_start), .axi_pause(ctrl_pause), .axi_soft_reset(ctrl_soft_reset),
        .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
        .status_data(status_data), .status_toggle(status_toggle));

endmodule
