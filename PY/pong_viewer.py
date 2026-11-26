# pong_viewer.py
# 보드에서 오는 "P,state,score,ball_x,ball_y,paddle_y" 를 화면에 그림
# 실행 : python pong_viewer.py COM3

import sys
import serial
import pygame

ser = serial.Serial(sys.argv[1], 115200, timeout=0.1)

pygame.init()
screen = pygame.display.set_mode((640, 480))
font = pygame.font.SysFont("consolas", 40)

score = 0
ball_x = 316
ball_y = 236
paddle_y = 208

while True:
    # 1. 키 입력
    for event in pygame.event.get():
        if event.type == pygame.QUIT:
            pygame.quit()
            sys.exit()
        if event.type == pygame.KEYDOWN and event.key == pygame.K_s:
            ser.write(b"s")

    # 2. 보드에서 온 줄 읽기
    while ser.in_waiting > 0:
        line = ser.readline().decode(errors="ignore").strip()
        v = line.split(",")
        if len(v) == 6 and v[0] == "P":
            score = int(v[2])
            ball_x = int(v[3])
            ball_y = int(v[4])
            paddle_y = int(v[5])

    # 3. 그리기
    screen.fill((0, 0, 0))
    pygame.draw.rect(screen, (255, 255, 255), (16, paddle_y, 8, 64))
    pygame.draw.rect(screen, (255, 255, 255), (ball_x, ball_y, 8, 8))
    screen.blit(font.render(str(score), True, (255, 255, 255)), (300, 10))
    pygame.display.flip()