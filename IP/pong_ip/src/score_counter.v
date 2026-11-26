`timescale 1ns/1ps

module score_counter (clk, rst_n, init, hit, score, win);

input         clk;
input         rst_n;
input         init;
input         hit;
output [15:0] score;
output        win;

wire          clk;
wire          rst_n;
wire          init;
wire          hit;
reg    [15:0] score;
wire          win;

localparam [15:0] WIN_SCORE = 16'd99;

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0)        score <= 16'd0;
        else if (init == 1'b1)    score <= 16'd0;
        else if (hit == 1'b1)     score <= score + 16'd1;
end

assign win = (score == WIN_SCORE) ? 1'b1 : 1'b0;

endmodule
