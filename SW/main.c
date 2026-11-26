//==============================================================
// main.c : Pong 모니터 (Zynq PS, Vitis standalone)
//   PL의 pong_ip 레지스터를 AXI로 읽어서 UART(115200)로 PC에 보냄
//   PC에서 온 키로 CTRL / CONFIG 레지스터를 씀
//
//   UART로 나가는 한 줄 (약 60Hz)
//     P,<state>,<score>,<ball_x>,<ball_y>,<paddle_y>
//
//   PC -> 보드 키
//     s : start      p : pause 토글      r : soft reset
//     1 / 2 / 3 : 공 속도 느림 / 보통 / 빠름 (패들은 보통)
//==============================================================
#include "xil_io.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "xuartps_hw.h"
#include "sleep.h"

// ---- pong_ip 주소 (Address Editor 값과 같아야 함) ----
#ifdef XPAR_PONG_IP_0_BASEADDR
#define PONG_BASE XPAR_PONG_IP_0_BASEADDR
#else
#define PONG_BASE 0x43C00000
#endif

#define REG_CTRL    0x00
#define REG_STATUS  0x04
#define REG_SCORE   0x08
#define REG_ID      0x0C
#define REG_CONFIG  0x14
#define REG_POS     0x18

#define CTRL_START  0x1
#define CTRL_PAUSE  0x2
#define CTRL_SRST   0x4

#define PONG_ID     0x504F4E47   // "PONG"

static u32 rd(u32 off)          { return Xil_In32(PONG_BASE + off); }
static void wr(u32 off, u32 v)  { Xil_Out32(PONG_BASE + off, v); }

//--------------------------------------------------------------
// PL 리셋 다시 걸기
//   비트스트림을 올릴 때 PS 클럭이 아직 없어서 Clock Wizard가
//   lock을 못 하는 경우가 있음 -> FCLK_RESET을 한 번 걸었다 풀어
//   25MHz를 다시 살림
//--------------------------------------------------------------
static void pl_reset(void)
{
	Xil_Out32(0xF8000008, 0xDF0D);   // SLCR_UNLOCK
	Xil_Out32(0xF8000240, 0xF);      // FPGA_RST_CTRL : FCLK_RESET0~3 걸기
	usleep(100000);
	Xil_Out32(0xF8000240, 0x0);      // 풀기 -> MMCM 재시작
	usleep(500000);                  // lock + 25MHz 리셋 해제 대기
}

// PC에서 키가 왔으면 하나 읽음 (없으면 -1, 기다리지 않음)
static int try_getc(void)
{
	if (XUartPs_IsReceiveData(STDIN_BASEADDRESS))
		return (int)XUartPs_ReadReg(STDIN_BASEADDRESS, XUARTPS_FIFO_OFFSET);
	return -1;
}

int main(void)
{
	u32 pause = 0;

	pl_reset();

	u32 id = rd(REG_ID);
	if (id != PONG_ID) {
		xil_printf("E,ID mismatch 0x%08x (check address / bitstream)\r\n", id);
		return 1;
	}
	xil_printf("I,pong_ip ready, ID=0x%08x\r\n", id);
	wr(REG_CONFIG, (1 << 2) | 1);   // 시작 속도 : 공 보통, 패들 보통

	while (1) {
		// ---- 1) PC 키 처리 ----
		int c = try_getc();
		switch (c) {
		case 's': wr(REG_CTRL, CTRL_START | pause);  break;
		case 'p': pause ^= CTRL_PAUSE; wr(REG_CTRL, pause); break;
		case 'r': pause = 0; wr(REG_CTRL, CTRL_SRST); break;
		case '1': wr(REG_CONFIG, (1 << 2) | 0); break;   // 공 느림
		case '2': wr(REG_CONFIG, (1 << 2) | 1); break;   // 공 보통
		case '3': wr(REG_CONFIG, (1 << 2) | 2); break;   // 공 빠름
		default: break;
		}

		// ---- 2) 상태 읽기 ----
		u32 state = rd(REG_STATUS) & 0x3;
		u32 score = rd(REG_SCORE) & 0xFFFF;
		u32 pos   = rd(REG_POS);
		u32 bx = pos & 0x3FF;
		u32 by = (pos >> 10) & 0x3FF;
		u32 py = (pos >> 20) & 0x3FF;

		// ---- 3) PC로 보내기 ----
		xil_printf("P,%d,%d,%d,%d,%d\r\n", state, score, bx, by, py);

		usleep(16000);   // 약 60Hz
	}
	return 0;
}