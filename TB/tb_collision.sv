`timescale 1ns/1ps

// collision_detect는 조합이라 클럭 없이 값 넣고 #1 뒤에 봄
module tb_collision;

reg frame_tick, play;
reg [9:0] ball_x, ball_y, paddle_y;
reg dir_x, dir_y;
wire flip_x, flip_y, hit, miss;

integer fail;

collision_detect dut (
    .frame_tick(frame_tick), .play(play),
    .ball_x(ball_x), .ball_y(ball_y),
    .dir_x(dir_x), .dir_y(dir_y),
    .paddle_y(paddle_y),
    .speed_x(4'd5), .speed_y(4'd5),
    .flip_x(flip_x), .flip_y(flip_y), .hit(hit), .miss(miss)
);

// out = {flip_x, flip_y, hit, miss}
task chk(input [9:0] x, input [9:0] y, input dx, input dy, input [3:0] out);
begin
    ball_x = x; ball_y = y; dir_x = dx; dir_y = dy;
    #1;
    if ({flip_x, flip_y, hit, miss} !== out) begin
        $display("[FAIL] ball=(%0d,%0d) dir=%b%b : out=%b exp=%b", x, y, dx, dy, {flip_x, flip_y, hit, miss}, out);
        fail = fail + 1;
    end
end
endtask

initial begin
    fail = 0;
    frame_tick = 1;
    play = 1;
    paddle_y = 208;

    chk(300, 200, 1, 1, 4'b0000);   // 아무것도 없음
    chk(300,   3, 1, 0, 4'b0100);   // 위 벽
    chk(630, 200, 1, 1, 4'b1000);   // 오른쪽 벽
    chk( 20, 236, 0, 1, 4'b1010);   // 패들
    chk( 10, 100, 0, 1, 4'b0001);   // 놓침

    frame_tick = 0;
    chk( 20, 236, 0, 1, 4'b1000);   // tick 아니면 hit 없음

    if (fail == 0) $display("[PASS] tb_collision");
    else           $display("[FAIL] tb_collision : %0d errors", fail);
    $finish;
end

endmodule
