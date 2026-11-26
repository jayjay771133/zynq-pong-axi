//==============================================================
// btn_sync : 비동기 1비트 입력 동기화 + 눌린 순간 검출 (25MHz 도메인)
//   - 버튼이나 100MHz 쪽 신호처럼 아무 때나 바뀌는 입력을 받음
//   - sync_1, sync_2 : 2-FF 동기화 (sync_1은 metastable 가능 -> 바깥에서 안 씀)
//   - prev           : sync_2의 한 클럭 전 값 (변화 검출용)
//   - level          : 지금 1인가 (2클럭 지연)
//   - rise           : 방금 0 -> 1이 됐나 (1클럭 펄스)
//
//   in ──→ [sync_1] ──→ [sync_2] ──→ [prev]
//                          │            │
//                        level     rise = sync_2 == 1 && prev == 0
//==============================================================

`timescale 1ns/1ps

module btn_sync (clk, rst_n, in, level, rise);

input  clk;
input  rst_n;
input  in;
output level;
output rise;

wire   clk;
wire   rst_n;
wire   in;
wire   level;
wire   rise;

reg    sync_1;
reg    sync_2;
reg    prev;

always @(posedge clk or negedge rst_n) begin
        if (rst_n == 1'b0) begin
                sync_1 <= 1'b0;
                sync_2 <= 1'b0;
                prev   <= 1'b0;
        end
        else begin
                sync_1 <= in;
                sync_2 <= sync_1;
                prev   <= sync_2;
        end
end

assign level = sync_2;
assign rise  = (sync_2 == 1'b1 && prev == 1'b0) ? 1'b1 : 1'b0;

endmodule
