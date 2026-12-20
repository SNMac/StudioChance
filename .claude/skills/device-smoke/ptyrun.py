#!/usr/bin/env python3
"""ptyrun.py <fifo> <logfile> <command...>

flutter run을 pty 안에서 실행하고, FIFO로 받은 키(r/R/q)를 그대로 전달한다.
출력은 logfile에 계속 덧붙인다.
"""
import os
import pty
import subprocess
import sys
import threading

fifo, logfile, cmd = sys.argv[1], sys.argv[2], sys.argv[3:]

master, slave = pty.openpty()
proc = subprocess.Popen(cmd, stdin=slave, stdout=slave, stderr=slave, close_fds=True)
os.close(slave)


def pump_out():
    with open(logfile, "ab", buffering=0) as log:
        while True:
            try:
                data = os.read(master, 4096)
            except OSError:
                break
            if not data:
                break
            log.write(data)


def pump_in():
    # writer가 닫힐 때마다 다시 열어 여러 번 키를 보낼 수 있게 한다
    while True:
        with open(fifo, "rb", buffering=0) as f:
            while True:
                data = f.read(1)
                if not data:
                    break
                try:
                    os.write(master, data)
                except OSError:
                    return


threading.Thread(target=pump_out, daemon=True).start()
threading.Thread(target=pump_in, daemon=True).start()
sys.exit(proc.wait())
