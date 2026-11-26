//==============================================================
// axi_lite_slave : Pong IP의 AXI4-Lite 레지스터 블록 (100MHz 도메인)
//
//  레지스터 맵 (오프셋)
//    0x00 CTRL     R/W  [0] start      : 1 쓰면 시작 펄스
//                       [1] pause      : 1이면 일시정지 (레벨)
//                       [2] soft_reset : 1 쓰면 IDLE로 펄스
//                       [3] test_mode  : 1이면 Color Bar (레벨)
//    0x04 STATUS   R    [1:0] state (0 IDLE, 1 PLAY, 2 OVER)
//    0x08 SCORE    R    [15:0] score
//    0x0C ID       R    32'h504F4E47 ("PONG")
//    0x10 BUILD_ID R    Git 커밋 해시 (빌드 때 parameter로 주입)
//    0x14 CONFIG   R/W  [1:0] ball_level    0 느림(1) 1 보통(5) 2 빠름(10)
//                       [3:2] paddle_level  0 느림(1) 1 보통(5) 2 빠름(10)
//                       * 기본값 : 둘 다 1 (보통)
//                       * 3은 예약 -> 보통(5)으로 동작
//                       * 단계 -> 픽셀 속도 변환은 game_core_top에서 함
//
//  구조
//    1) 핸드셰이크 판정      : 채널마다 VALID && READY
//    2) 받는 채널 AW, W, AR  : 슬레이브가 READY를 만들고, 전송 순간 저장
//    3) 보내는 채널 B, R     : 슬레이브가 VALID를 만들고, 가져가면 내림
//    4) 레지스터             : CTRL / CONFIG 쓰기, 읽기용 주소 case
//    5) CDC                  : 100MHz -> 25MHz (CONFIG), 25MHz -> 100MHz (STATUS)
//==============================================================
`timescale 1ns/1ps

module axi_lite_slave (s_axi_aclk, s_axi_aresetn,
                       s_axi_awaddr, s_axi_awprot, s_axi_awvalid, s_axi_awready,
                       s_axi_wdata, s_axi_wstrb, s_axi_wvalid, s_axi_wready,
                       s_axi_bresp, s_axi_bvalid, s_axi_bready,
                       s_axi_araddr, s_axi_arprot, s_axi_arvalid, s_axi_arready,
                       s_axi_rdata, s_axi_rresp, s_axi_rvalid, s_axi_rready,
                       ctrl_start, ctrl_pause, ctrl_soft_reset, ctrl_test_mode,
                       cfg_data, cfg_toggle,
                       status_data, status_toggle);

parameter [31:0] BUILD_ID = 32'h0000_0000;   // 밖(TCL 빌드)에서 커밋 해시로 바꿈

//==============================================================
// 포트 : 모두 "슬레이브 기준" 방향
//==============================================================
input         s_axi_aclk;       // 100MHz (PS FCLK_CLK0)
input         s_axi_aresetn;    // 100MHz 도메인 리셋 (active low)

// ---- AW : 쓰기 주소 (Master -> Slave) ----
input  [4:0]  s_axi_awaddr;
input  [2:0]  s_axi_awprot;
input         s_axi_awvalid;
output        s_axi_awready;

// ---- W : 쓰기 데이터 (Master -> Slave) ----
input  [31:0] s_axi_wdata;
input  [3:0]  s_axi_wstrb;
input         s_axi_wvalid;
output        s_axi_wready;

// ---- B : 쓰기 응답 (Slave -> Master) ----
output [1:0]  s_axi_bresp;
output        s_axi_bvalid;
input         s_axi_bready;

// ---- AR : 읽기 주소 (Master -> Slave) ----
input  [4:0]  s_axi_araddr;
input  [2:0]  s_axi_arprot;
input         s_axi_arvalid;
output        s_axi_arready;

// ---- R : 읽기 데이터 + 읽기 응답 (Slave -> Master) ----
output [31:0] s_axi_rdata;
output [1:0]  s_axi_rresp;
output        s_axi_rvalid;
input         s_axi_rready;

// ---- game_core_top 쪽 (일반 wire, AXI 아님) ----
output        ctrl_start;       // 시작 펄스 (16클럭으로 늘림)
output        ctrl_pause;       // 일시정지 레벨
output        ctrl_soft_reset;  // 리셋 펄스 (16클럭으로 늘림)
output        ctrl_test_mode;   // Color Bar 레벨
output [3:0]  cfg_data;         // {paddle_level, ball_level}
output        cfg_toggle;       // CONFIG를 쓸 때마다 뒤집힘
input  [17:0] status_data;      // {state[1:0], score[15:0]} (25MHz 도메인)
input         status_toggle;    // status_data가 바뀔 때마다 뒤집힘

wire          s_axi_aclk, s_axi_aresetn;
wire [4:0]    s_axi_awaddr, s_axi_araddr;
wire [2:0]    s_axi_awprot, s_axi_arprot;
wire          s_axi_awvalid, s_axi_wvalid, s_axi_bready, s_axi_arvalid, s_axi_rready;
wire [31:0]   s_axi_wdata;
wire [3:0]    s_axi_wstrb;
wire          s_axi_awready, s_axi_wready, s_axi_arready;
reg           s_axi_bvalid, s_axi_rvalid;
reg  [31:0]   s_axi_rdata;
wire [1:0]    s_axi_bresp, s_axi_rresp;
wire [17:0]   status_data;
wire          status_toggle;
reg           ctrl_pause, ctrl_test_mode;
wire          ctrl_start, ctrl_soft_reset;
wire [3:0]    cfg_data;
reg           cfg_toggle;

//==============================================================
// 상수
//==============================================================
localparam [31:0] ID      = 32'h504F_4E47;   // "PONG"
localparam [1:0]  RESP_OK = 2'b00;

localparam [2:0] REG_CTRL     = 3'd0;        // 0x00
localparam [2:0] REG_STATUS   = 3'd1;        // 0x04
localparam [2:0] REG_SCORE    = 3'd2;        // 0x08
localparam [2:0] REG_ID       = 3'd3;        // 0x0C
localparam [2:0] REG_BUILD_ID = 3'd4;        // 0x10
localparam [2:0] REG_CONFIG   = 3'd5;        // 0x14

localparam [1:0] LEVEL_NORMAL = 2'd1;        // 기본값 : 보통

//==============================================================
// 내부 상태
//==============================================================
reg        aw_got, w_got;
reg [4:0]  wr_addr;
reg [31:0] wr_data;
reg [3:0]  wr_strb;

//==============================================================
// 1) 핸드셰이크 판정
//==============================================================
wire aw_hs = s_axi_awvalid && s_axi_awready;
wire w_hs  = s_axi_wvalid  && s_axi_wready;
wire b_hs  = s_axi_bvalid  && s_axi_bready;
wire ar_hs = s_axi_arvalid && s_axi_arready;
wire r_hs  = s_axi_rvalid  && s_axi_rready;

// 순서 규칙 1 : AW와 W가 둘 다 모여야 쓴다 (둘의 순서는 상관없음)
wire do_write = aw_got && w_got && !s_axi_bvalid;

//==============================================================
// 2) 받는 채널 (AW, W, AR) : 우리가 READY를 만든다
//==============================================================
assign s_axi_awready = !aw_got && !s_axi_bvalid;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
                aw_got  <= 1'b0;
                wr_addr <= 5'd0;
        end
        else if (aw_hs) begin
                aw_got  <= 1'b1;
                wr_addr <= s_axi_awaddr;
        end
        else if (do_write) begin
                aw_got  <= 1'b0;
        end
end

assign s_axi_wready = !w_got && !s_axi_bvalid;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
                w_got   <= 1'b0;
                wr_data <= 32'd0;
                wr_strb <= 4'd0;
        end
        else if (w_hs) begin
                w_got   <= 1'b1;
                wr_data <= s_axi_wdata;
                wr_strb <= s_axi_wstrb;
        end
        else if (do_write) begin
                w_got   <= 1'b0;
        end
end

assign s_axi_arready = !s_axi_rvalid;

//==============================================================
// 3) 보내는 채널 (B, R) : 우리가 VALID를 만든다
//==============================================================

// ---- B : 순서 규칙 1의 결과. 다 썼으면 "잘 썼어" ----
assign s_axi_bresp = RESP_OK;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)  s_axi_bvalid <= 1'b0;
        else if (do_write)   s_axi_bvalid <= 1'b1;
        else if (b_hs)       s_axi_bvalid <= 1'b0;
end

// ---- R : 순서 규칙 2. AR을 받아야 값 + 응답을 같이 보냄 ----
assign s_axi_rresp = RESP_OK;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)  s_axi_rvalid <= 1'b0;
        else if (ar_hs)      s_axi_rvalid <= 1'b1;
        else if (r_hs)       s_axi_rvalid <= 1'b0;
end

reg [31:0] rd_mux;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)  s_axi_rdata <= 32'd0;
        else if (ar_hs)      s_axi_rdata <= rd_mux;
end

//==============================================================
// 4) 레지스터
//==============================================================

// ---- CTRL (0x00) ----
wire wr_ctrl = do_write && (wr_addr[4:2] == REG_CTRL) && wr_strb[0];

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)   ctrl_pause <= 1'b0;
        else if (wr_ctrl)     ctrl_pause <= wr_data[1];
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)   ctrl_test_mode <= 1'b0;
        else if (wr_ctrl)     ctrl_test_mode <= wr_data[3];
end

// start / soft_reset : 1을 쓰면 16클럭 동안 1 (25MHz 쪽이 놓치지 않게)
reg [3:0] start_cnt, srst_cnt;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)              start_cnt <= 4'd0;
        else if (wr_ctrl && wr_data[0])  start_cnt <= 4'd15;
        else if (start_cnt != 4'd0)      start_cnt <= start_cnt - 4'd1;
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)              srst_cnt <= 4'd0;
        else if (wr_ctrl && wr_data[2])  srst_cnt <= 4'd15;
        else if (srst_cnt != 4'd0)       srst_cnt <= srst_cnt - 4'd1;
end

assign ctrl_start      = (start_cnt != 4'd0);
assign ctrl_soft_reset = (srst_cnt  != 4'd0);

// ---- CONFIG (0x14) : 하위 바이트에 단계 2개 ----
wire wr_cfg = do_write && (wr_addr[4:2] == REG_CONFIG) && wr_strb[0];

reg [1:0] cfg_ball, cfg_paddle;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)   cfg_ball <= LEVEL_NORMAL;
        else if (wr_cfg)      cfg_ball <= wr_data[1:0];
end

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)   cfg_paddle <= LEVEL_NORMAL;
        else if (wr_cfg)      cfg_paddle <= wr_data[3:2];
end

// 새 값을 썼다는 표시 : toggle 1비트만 25MHz로 넘김 (5번 참고)
always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)   cfg_toggle <= 1'b0;
        else if (wr_cfg)      cfg_toggle <= ~cfg_toggle;
end

assign cfg_data = {cfg_paddle, cfg_ball};

// ---- 읽기 mux ----
reg [17:0] status_q;

always @(*) begin
        rd_mux = 32'd0;
        case (s_axi_araddr[4:2])
                REG_CTRL:     rd_mux = {28'd0, ctrl_test_mode, 1'b0, ctrl_pause, 1'b0};
                REG_STATUS:   rd_mux = {30'd0, status_q[17:16]};
                REG_SCORE:    rd_mux = {16'd0, status_q[15:0]};
                REG_ID:       rd_mux = ID;
                REG_BUILD_ID: rd_mux = BUILD_ID;
                REG_CONFIG:   rd_mux = {28'd0, cfg_paddle, cfg_ball};
                default:      rd_mux = 32'd0;
        endcase
end

//==============================================================
// 5) CDC
//   보내는 쪽 : 값을 고정해두고 toggle만 뒤집음
//   받는 쪽   : toggle을 2-FF로 받고, 바뀐 순간 고정된 값을 한 번에 저장
//   - 25MHz -> 100MHz : STATUS (여기서 받음)
//   - 100MHz -> 25MHz : CONFIG (game_core_top에서 받음, 같은 방식)
//==============================================================
reg tog_s1, tog_s2, tog_s3;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn) begin
                tog_s1 <= 1'b0;
                tog_s2 <= 1'b0;
                tog_s3 <= 1'b0;
        end
        else begin
                tog_s1 <= status_toggle;
                tog_s2 <= tog_s1;
                tog_s3 <= tog_s2;
        end
end

wire status_new = tog_s2 ^ tog_s3;

always @(posedge s_axi_aclk or negedge s_axi_aresetn) begin
        if (!s_axi_aresetn)   status_q <= 18'd0;
        else if (status_new)  status_q <= status_data;
end

endmodule
