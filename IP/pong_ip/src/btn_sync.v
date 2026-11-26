//==============================================================
// btn_sync : 비동기 1비트 입력 동기화 + 눌린 순간 검출
//   - sync1, sync2 : 2-FF 동기화 (sync1은 metastable 가능)
//   - prev         : 직전 값 (변화 검출용)
//   - level        : 지금 눌려 있음 (2클럭 지연)
//   - rise         : 방금 눌림 (1클럭 펄스)
//==============================================================
`timescale 1ns/1ps

module btn_sync (clk, rst_n, in, level, rise);

input  clk, rst_n;
input  in;              // 다른 클럭 영역 또는 버튼
output level, rise;

wire   clk, rst_n, in;
wire   level, rise;
reg    sync1, sync2, prev;

always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
                sync1 <= 1'b0;
                sync2 <= 1'b0;
                prev  <= 1'b0;
        end
        else begin
                sync1 <= in;
                sync2 <= sync1;
                prev  <= sync2;
        end
end

assign level = sync2;
assign rise  = sync2 & ~prev;

endmodule
