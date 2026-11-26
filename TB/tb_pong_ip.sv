`timescale 1ns/1ps

// pong_ip 전체 : ps(axi master) -> 게임 -> ps
// main.c에서 하는 순서랑 똑같이 해봄
module tb_pong_ip;

reg aclk, pclk;       // 100MHz, 25MHz
reg rst_n;

reg  [4:0]  awaddr;
reg         awvalid;
wire        awready;
reg  [31:0] wdata;
reg         wvalid;
wire        wready;
wire        bvalid;
reg  [4:0]  araddr;
reg         arvalid;
wire        arready;
wire [31:0] rdata;
wire        rvalid;

integer fail;
reg [31:0] v;

pong_ip dut (
    .s_axi_aclk(aclk), .s_axi_aresetn(rst_n),
    .s_axi_awaddr(awaddr), .s_axi_awprot(3'd0), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
    .s_axi_wdata(wdata), .s_axi_wstrb(4'hF), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
    .s_axi_bresp(), .s_axi_bvalid(bvalid), .s_axi_bready(1'b1),
    .s_axi_araddr(araddr), .s_axi_arprot(3'd0), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
    .s_axi_rdata(rdata), .s_axi_rresp(), .s_axi_rvalid(rvalid), .s_axi_rready(1'b1),
    .pix_clk(pclk), .pix_rst_n(rst_n), .btn(3'b000)
);

defparam dut.u_core.u_input.u_tick.TICK_MAX = 50;

always #5  aclk = ~aclk;
always #20 pclk = ~pclk;

task axi_wr(input [4:0] a, input [31:0] d);
begin
    @(negedge aclk) begin awaddr = a; wdata = d; awvalid = 1; wvalid = 1; end
    @(posedge aclk);
    while (!(awready && wready)) @(posedge aclk);
    @(negedge aclk) begin awvalid = 0; wvalid = 0; end
    while (!bvalid) @(posedge aclk);
    @(negedge aclk);
end
endtask

task axi_rd(input [4:0] a, output [31:0] d);
begin
    @(negedge aclk) begin araddr = a; arvalid = 1; end
    @(posedge aclk);
    while (!arready) @(posedge aclk);
    @(negedge aclk) arvalid = 0;
    while (!rvalid) @(posedge aclk);
    d = rdata;
    @(negedge aclk);
end
endtask

initial begin
    fail = 0;
    aclk = 0;
    pclk = 0;
    rst_n = 0;
    awaddr = 0; awvalid = 0; wdata = 0; wvalid = 0;
    araddr = 0; arvalid = 0;

    #100 rst_n = 1;
    repeat (100) @(posedge aclk);

    axi_rd(5'h0C, v);
    if (v != 32'h504F4E47) begin $display("[FAIL] ID : v=%h", v); fail = fail + 1; end

    axi_wr(5'h00, 32'h1);          // start
    repeat (1000) @(posedge aclk);
    axi_rd(5'h04, v);
    if (v != 1) begin $display("[FAIL] start : status=%0d", v); fail = fail + 1; end

    axi_rd(5'h18, v);
    if (v[9:0] == 316 && v[19:10] == 236) begin $display("[FAIL] POS : ball not moving"); fail = fail + 1; end

    axi_wr(5'h00, 32'h4);          // soft_reset
    repeat (600) @(posedge aclk);
    axi_rd(5'h04, v);
    if (v != 0) begin $display("[FAIL] soft_reset : status=%0d", v); fail = fail + 1; end

    if (fail == 0) $display("[PASS] tb_pong_ip");
    else           $display("[FAIL] tb_pong_ip : %0d errors", fail);
    $finish;
end

endmodule
