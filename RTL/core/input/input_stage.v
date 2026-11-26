`timescale 1ns/1ps

module input_stage (clk, rst_n,
                    btn, axi_start, axi_pause, axi_soft_reset,
                    cfg_data, cfg_toggle,
                    frame_tick, btn_up, btn_down, start, pause, soft_reset,
                    ball_speed, paddle_speed);

input        clk;
input        rst_n;
input  [2:0] btn;
input        axi_start;
input        axi_pause;
input        axi_soft_reset;
input  [3:0] cfg_data;
input        cfg_toggle;
output       frame_tick;
output       btn_up;
output       btn_down;
output       start;
output       pause;
output       soft_reset;
output [3:0] ball_speed;
output [3:0] paddle_speed;

wire         clk;
wire         rst_n;
wire   [2:0] btn;
wire         axi_start;
wire         axi_pause;
wire         axi_soft_reset;
wire   [3:0] cfg_data;
wire         cfg_toggle;
wire         frame_tick;
wire         btn_up;
wire         btn_down;
wire         start;
wire         pause;
wire         soft_reset;
wire   [3:0] ball_speed;
wire   [3:0] paddle_speed;

wire         bstart_rise;
wire         astart_rise;

btn_sync u_up     (.clk(clk), .rst_n(rst_n), .in(btn[0]),         .level(btn_up),   .rise());
btn_sync u_down   (.clk(clk), .rst_n(rst_n), .in(btn[1]),         .level(btn_down), .rise());
btn_sync u_bstart (.clk(clk), .rst_n(rst_n), .in(btn[2]),         .level(),         .rise(bstart_rise));
btn_sync u_astart (.clk(clk), .rst_n(rst_n), .in(axi_start),      .level(),         .rise(astart_rise));
btn_sync u_pause  (.clk(clk), .rst_n(rst_n), .in(axi_pause),      .level(pause),    .rise());
btn_sync u_srst   (.clk(clk), .rst_n(rst_n), .in(axi_soft_reset), .level(),         .rise(soft_reset));

cfg_sync u_cfg (.clk(clk), .rst_n(rst_n), .cfg_data(cfg_data), .cfg_toggle(cfg_toggle), .ball_speed(ball_speed), .paddle_speed(paddle_speed));

tick_gen u_tick (.clk(clk), .rst_n(rst_n), .frame_tick(frame_tick));

assign start = (bstart_rise == 1'b1 || astart_rise == 1'b1) ? 1'b1 : 1'b0;

endmodule
