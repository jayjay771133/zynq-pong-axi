//==============================================================
// game_core_top : 게임 + 영상 (25MHz 도메인 전체)
//   - AXI는 여기까지 안 들어옴. axi_lite_slave가 만든 일반 wire만 받음
//   - 100MHz에서 오는 신호는 모두 여기서 동기화
//       1비트 (start, pause, soft_reset, test_mode) : btn_sync (2-FF)
//       4비트 CONFIG (속도 단계)                    : toggle 동기화 + 한 번에 저장
//==============================================================
`timescale 1ns/1ps

module game_core_top (clk, rst_n, btn,
                      axi_start, axi_pause, axi_soft_reset, axi_test_mode,
                      cfg_data, cfg_toggle,
                      vid_r, vid_g, vid_b, vid_hsync, vid_vsync, vid_de,
                      status_data, status_toggle);

input         clk, rst_n;          // 25MHz, 25MHz 도메인 리셋
input  [2:0]  btn;                 // [0] up, [1] down, [2] start (보드 버튼)
input         axi_start, axi_pause, axi_soft_reset, axi_test_mode;   // 100MHz 도메인
input  [3:0]  cfg_data;            // {paddle_level, ball_level} 100MHz 도메인, 쓸 때만 바뀜
input         cfg_toggle;          // 100MHz 도메인
output [7:0]  vid_r, vid_g, vid_b;
output        vid_hsync, vid_vsync, vid_de;
output [17:0] status_data;         // {state, score} -> 100MHz로
output        status_toggle;

wire          clk, rst_n;
wire   [2:0]  btn;
wire          axi_start, axi_pause, axi_soft_reset, axi_test_mode;
wire   [3:0]  cfg_data;
wire          cfg_toggle;
wire   [7:0]  vid_r, vid_g, vid_b;
wire          vid_hsync, vid_vsync, vid_de;
reg    [17:0] status_data;
reg           status_toggle;

//==============================================================
// 1) 입력 동기화 (1비트)
//==============================================================
wire btn_up, btn_down, btn_start, axi_start_p, pause, soft_reset, test_mode;

btn_sync u_up    (.clk(clk), .rst_n(rst_n), .in(btn[0]),         .level(btn_up),     .rise());
btn_sync u_down  (.clk(clk), .rst_n(rst_n), .in(btn[1]),         .level(btn_down),   .rise());
btn_sync u_start (.clk(clk), .rst_n(rst_n), .in(btn[2]),         .level(),           .rise(btn_start));
btn_sync u_astart(.clk(clk), .rst_n(rst_n), .in(axi_start),      .level(),           .rise(axi_start_p));
btn_sync u_pause (.clk(clk), .rst_n(rst_n), .in(axi_pause),      .level(pause),      .rise());
btn_sync u_srst  (.clk(clk), .rst_n(rst_n), .in(axi_soft_reset), .level(),           .rise(soft_reset));
btn_sync u_test  (.clk(clk), .rst_n(rst_n), .in(axi_test_mode),  .level(test_mode),  .rise());

wire start = btn_start | axi_start_p;     // 버튼이든 CPU든 시작

//==============================================================
// 2) CONFIG 동기화 (4비트) : axi_lite_slave의 STATUS 받는 방식과 같음
//==============================================================
reg cfg_s1, cfg_s2, cfg_s3;

always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
                cfg_s1 <= 1'b0;
                cfg_s2 <= 1'b0;
                cfg_s3 <= 1'b0;
        end
        else begin
                cfg_s1 <= cfg_toggle;      // 1단 : metastable 가능
                cfg_s2 <= cfg_s1;          // 2단 : 안정
                cfg_s3 <= cfg_s2;          // 직전 값
        end
end

wire cfg_new = cfg_s2 ^ cfg_s3;            // CPU가 CONFIG를 새로 씀

reg [3:0] cfg_q;

always @(posedge clk or negedge rst_n) begin
        if (!rst_n)        cfg_q <= 4'b0101;    // 둘 다 보통 (슬레이브 리셋값과 같게)
        else if (cfg_new)  cfg_q <= cfg_data;   // 이때 cfg_data는 이미 고정돼 있음
end

wire [1:0] ball_level   = cfg_q[1:0];
wire [1:0] paddle_level = cfg_q[3:2];

// ---- 단계 -> 픽셀 속도 : 0 느림 1, 1 보통 5, 2 빠름 10, 3 예약(보통) ----
reg [3:0] ball_speed, paddle_speed;

always @(*) begin
        case (ball_level)
                2'd0:    ball_speed = 4'd1;
                2'd2:    ball_speed = 4'd10;
                default: ball_speed = 4'd5;
        endcase
end

always @(*) begin
        case (paddle_level)
                2'd0:    paddle_speed = 4'd1;
                2'd2:    paddle_speed = 4'd10;
                default: paddle_speed = 4'd5;
        endcase
end

//==============================================================
// 3) 게임 블록
//==============================================================
wire [9:0]  x, y;
wire        active, hsync, vsync, frame_tick;
wire [1:0]  state;
wire        play, init;
wire [9:0]  paddle_y, ball_x, ball_y;
wire        dir_x, dir_y;
wire        flip_x, flip_y, hit, miss;
wire [15:0] score;
wire [3:0]  score_tens, score_ones;

video_timing u_timing (.clk(clk), .rst_n(rst_n),
                       .x(x), .y(y), .active(active),
                       .hsync(hsync), .vsync(vsync), .frame_tick(frame_tick));

wire win = (score_tens == 4'd9) && (score_ones == 4'd9);   // 99점

game_fsm u_fsm (.clk(clk), .rst_n(rst_n),
                .start(start), .pause(pause), .soft_reset(soft_reset),
                .miss(miss), .win(win),
                .state(state), .play(play), .init(init));

paddle_ctrl u_paddle (.clk(clk), .rst_n(rst_n), .frame_tick(frame_tick),
                      .play(play), .init(init),
                      .btn_up(btn_up), .btn_down(btn_down),
                      .speed(paddle_speed), .paddle_y(paddle_y));

ball_ctrl u_ball (.clk(clk), .rst_n(rst_n), .frame_tick(frame_tick),
                  .play(play), .init(init), .flip_x(flip_x), .flip_y(flip_y),
                  .speed_x(ball_speed), .speed_y(ball_speed),     // 가로·세로 같은 속도 (45도)
                  .ball_x(ball_x), .ball_y(ball_y), .dir_x(dir_x), .dir_y(dir_y));

collision_detect u_collision (.frame_tick(frame_tick), .play(play),
                              .ball_x(ball_x), .ball_y(ball_y),
                              .dir_x(dir_x), .dir_y(dir_y), .paddle_y(paddle_y),
                              .speed_x(ball_speed), .speed_y(ball_speed),
                              .flip_x(flip_x), .flip_y(flip_y), .hit(hit), .miss(miss));

score_counter u_score (.clk(clk), .rst_n(rst_n), .clear(init), .hit(hit), .score(score));      // CPU용 (2진수)

score_bcd     u_bcd   (.clk(clk), .rst_n(rst_n), .clear(init), .hit(hit),
                       .tens(score_tens), .ones(score_ones));                                    // 화면용 (10진수)

game_renderer u_render (.clk(clk), .rst_n(rst_n),
                        .x(x), .y(y), .active(active),
                        .hsync_in(hsync), .vsync_in(vsync), .test_mode(test_mode),
                        .paddle_y(paddle_y), .ball_x(ball_x), .ball_y(ball_y),
                        .score_tens(score_tens), .score_ones(score_ones),
                        .r(vid_r), .g(vid_g), .b(vid_b),
                        .hsync(vid_hsync), .vsync(vid_vsync), .de(vid_de));

//==============================================================
// 4) 상태 내보내기 : 프레임마다 값 고정 + toggle 뒤집기 (-> 100MHz)
//==============================================================
always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
                status_data   <= 18'd0;
                status_toggle <= 1'b0;
        end
        else if (frame_tick) begin
                status_data   <= {state, score};
                status_toggle <= ~status_toggle;
        end
end

endmodule
