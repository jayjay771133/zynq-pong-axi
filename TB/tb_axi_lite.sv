`timescale 1ns/1ps

// axi_lite_slave 단독, tb가 master 역할 (100MHz)
module tb_axi_lite;

reg clk, rst_n;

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

wire ctrl_start, ctrl_pause, ctrl_soft_reset;
wire [3:0] cfg_data;
wire cfg_toggle;
reg  [47:0] status_data;
reg  status_toggle;

integer fail;
reg [31:0] rd;

axi_lite_slave dut (
    .s_axi_aclk(clk), .s_axi_aresetn(rst_n),
    .s_axi_awaddr(awaddr), .s_axi_awprot(3'd0), .s_axi_awvalid(awvalid), .s_axi_awready(awready),
    .s_axi_wdata(wdata), .s_axi_wstrb(4'hF), .s_axi_wvalid(wvalid), .s_axi_wready(wready),
    .s_axi_bresp(), .s_axi_bvalid(bvalid), .s_axi_bready(1'b1),
    .s_axi_araddr(araddr), .s_axi_arprot(3'd0), .s_axi_arvalid(arvalid), .s_axi_arready(arready),
    .s_axi_rdata(rdata), .s_axi_rresp(), .s_axi_rvalid(rvalid), .s_axi_rready(1'b1),
    .ctrl_start(ctrl_start), .ctrl_pause(ctrl_pause), .ctrl_soft_reset(ctrl_soft_reset),
    .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
    .status_data(status_data), .status_toggle(status_toggle)
);

always #5 clk = ~clk;

// aw, w 같이 올리고 ready 둘 다 보이면 내림
task wr(input [4:0] addr, input [31:0] data);
begin
    @(negedge clk);
    awaddr = addr; wdata = data;
    awvalid = 1; wvalid = 1;
    @(posedge clk);
    while (!(awready && wready)) @(posedge clk);
    @(negedge clk);
    awvalid = 0; wvalid = 0;
    while (!bvalid) @(posedge clk);
    @(negedge clk);
end
endtask

task rd_reg(input [4:0] addr, output [31:0] data);
begin
    @(negedge clk);
    araddr = addr; arvalid = 1;
    @(posedge clk);
    while (!arready) @(posedge clk);
    @(negedge clk) arvalid = 0;
    while (!rvalid) @(posedge clk);
    data = rdata;
    @(negedge clk);
end
endtask

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    awaddr = 0; awvalid = 0; wdata = 0; wvalid = 0;
    araddr = 0; arvalid = 0;
    status_data = 0; status_toggle = 0;

    #50;
    @(negedge clk) rst_n = 1;

    rd_reg(5'h0C, rd);
    if (rd != 32'h504F4E47) begin $display("[FAIL] ID : rd=%h", rd); fail = fail + 1; end

    // CTRL pause
    wr(5'h00, 32'h2);
    rd_reg(5'h00, rd);
    if (ctrl_pause != 1 || rd != 32'h2) begin
        $display("[FAIL] CTRL : pause=%b rd=%h", ctrl_pause, rd);
        fail = fail + 1;
    end

    wr(5'h14, 32'h6);
    if (cfg_data != 4'h6 || cfg_toggle != 1) begin
        $display("[FAIL] CONFIG : data=%h toggle=%b", cfg_data, cfg_toggle);
        fail = fail + 1;
    end

    // 25MHz쪽에서 값 보냈다고 치고 toggle
    status_data = {10'd208, 10'd236, 10'd316, 2'd1, 16'd42};
    status_toggle = 1;
    repeat (5) @(posedge clk);

    rd_reg(5'h08, rd);
    if (rd != 42) begin $display("[FAIL] SCORE : rd=%0d", rd); fail = fail + 1; end
    rd_reg(5'h18, rd);
    if (rd[9:0] != 316 || rd[19:10] != 236 || rd[29:20] != 208) begin
        $display("[FAIL] POS : rd=%h", rd);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_axi_lite");
    else           $display("[FAIL] tb_axi_lite : %0d errors", fail);
    $finish;
end

endmodule
