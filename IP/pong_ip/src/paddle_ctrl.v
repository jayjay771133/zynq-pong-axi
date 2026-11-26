`timescale 1ns/1ps

module paddle_ctrl (clk, rst_n, frame_tick, play, init, btn_up, btn_down, speed, paddle_y);

input        clk;
input        rst_n;
input        frame_tick;
input        play;
input        init;
input        btn_up;
input        btn_down;
input  [3:0] speed;
output [9:0] paddle_y;

wire         clk;
wire         rst_n;
wire         frame_tick;
wire         play;
wire         init;
wire         btn_up;
wire         btn_down;
wire   [3:0] speed;
reg    [9:0] paddle_y;

localparam [9:0] Y_INIT = 10'd208;
localparam [9:0] Y_MAX  = 10'd416;

wire   [9:0] step;
wire         move_up;
wire         move_down;
wire         can_up;
wire         can_down;
reg    [9:0] paddle_y_next;

assign step      = {6'd0, speed};

assign move_up   = (frame_tick == 1'b1 && play == 1'b1 && btn_up   == 1'b1 && btn_down == 1'b0) ? 1'b1 : 1'b0;
assign move_down = (frame_tick == 1'b1 && play == 1'b1 && btn_down == 1'b1 && btn_up   == 1'b0) ? 1'b1 : 1'b0;

assign can_up    = (paddle_y >= step)         ? 1'b1 : 1'b0;
assign can_down  = (paddle_y + step <= Y_MAX) ? 1'b1 : 1'b0;

always @(*) begin
        paddle_y_next = paddle_y;
        if      (move_up   == 1'b1 && can_up   == 1'b1)  paddle_y_next = paddle_y - step;
        else if (move_up   == 1'b1 && can_up   == 1'b0)  paddle_y_next = 10'd0;
        else if (move_down == 1'b1 && can_down == 1'b1)  paddle_y_next = paddle_y + step;
        else if (move_down == 1'b1 && can_down == 1'b0)  paddle_y_next = Y_MAX;
end

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0)       paddle_y <= Y_INIT;
        else if (init == 1'b1)   paddle_y <= Y_INIT;
        else                     paddle_y <= paddle_y_next;
end

endmodule
