`timescale 1ns/1ps

module status_out (clk, rst_n, frame_tick, state, score, ball_x, ball_y, paddle_y,
                   status_data, status_toggle);

input         clk;
input         rst_n;
input         frame_tick;
input  [1:0]  state;
input  [15:0] score;
input  [9:0]  ball_x;
input  [9:0]  ball_y;
input  [9:0]  paddle_y;
output [47:0] status_data;
output        status_toggle;

wire          clk;
wire          rst_n;
wire          frame_tick;
wire   [1:0]  state;
wire   [15:0] score;
wire   [9:0]  ball_x;
wire   [9:0]  ball_y;
wire   [9:0]  paddle_y;
reg    [47:0] status_data;
reg           status_toggle;

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0) begin
                status_data   <= 48'd0;
                status_toggle <= 1'b0;
        end
        else if (frame_tick == 1'b1) begin
                status_data   <= {paddle_y, ball_y, ball_x, state, score};
                status_toggle <= ~status_toggle;
        end
end

endmodule
