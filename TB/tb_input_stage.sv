`timescale 1ns/1ps

// input_stage 연결 확인용
module tb_input_stage;

reg clk, rst_n;
reg [2:0] btn;
reg axi_start, axi_pause, axi_soft_reset;
reg [3:0] cfg_data;
reg cfg_toggle;

wire frame_tick, btn_up, btn_down, start, pause, soft_reset;
wire [3:0] ball_speed, paddle_speed;

integer fail;
integer n;

input_stage dut (
    .clk(clk), .rst_n(rst_n),
    .btn(btn),
    .axi_start(axi_start), .axi_pause(axi_pause), .axi_soft_reset(axi_soft_reset),
    .cfg_data(cfg_data), .cfg_toggle(cfg_toggle),
    .frame_tick(frame_tick),
    .btn_up(btn_up), .btn_down(btn_down),
    .start(start), .pause(pause), .soft_reset(soft_reset),
    .ball_speed(ball_speed), .paddle_speed(paddle_speed)
);

always #20 clk = ~clk;

initial begin
    fail = 0;
    clk = 0;
    rst_n = 0;
    btn = 0;
    axi_start = 0; axi_pause = 0; axi_soft_reset = 0;
    cfg_data = 4'b0101; cfg_toggle = 0;

    #100;
    @(negedge clk) rst_n = 1;

    btn = 3'b001;
    repeat (4) @(posedge clk); #1;
    if (!(btn_up == 1 && btn_down == 0)) begin
        $display("[FAIL] btn[0] : up=%b down=%b", btn_up, btn_down);
        fail = fail + 1;
    end

    // 시작 버튼 길게
    n = 0;
    btn = 3'b100;
    repeat (10) begin @(posedge clk); #1; if (start) n = n + 1; end
    btn = 0;
    if (n != 1) begin
        $display("[FAIL] btn start : pulse=%0d", n);
        fail = fail + 1;
    end

    // axi_start (16clk 늘린 거 흉내 -> 4clk)
    n = 0;
    axi_start = 1;
    repeat (4) begin @(posedge clk); #1; if (start) n = n + 1; end
    axi_start = 0;
    repeat (4) begin @(posedge clk); #1; if (start) n = n + 1; end
    if (n != 1) begin
        $display("[FAIL] axi start : pulse=%0d", n);
        fail = fail + 1;
    end

    cfg_data = 4'b1010;
    cfg_toggle = 1;
    repeat (5) @(posedge clk); #1;
    if (ball_speed != 10 || paddle_speed != 10) begin
        $display("[FAIL] config : ball=%0d paddle=%0d", ball_speed, paddle_speed);
        fail = fail + 1;
    end

    if (fail == 0) $display("[PASS] tb_input_stage");
    else           $display("[FAIL] tb_input_stage : %0d errors", fail);
    $finish;
end

endmodule
