#!/usr/bin/env python3
"""Simple RC packet sender for Betaflight SITL UDP port 9004."""

import socket
import struct
import time

HOST = "127.0.0.1"
PORT = 9004
RATE_HZ = 50
MID = 1500
LOW = 1000
CHANNEL_COUNT = 16

RC_SPI_ROLL = 0
RC_SPI_PITCH = 1
RC_SPI_THROTTLE = 2
RC_SPI_YAW = 3
RC_SPI_AUX1 = 4
RC_SPI_AUX2 = 5


def build_packet(channels):
    payload = struct.pack("<d", time.time())
    payload += struct.pack(f"<{CHANNEL_COUNT}H", *channels)
    return payload


def send_for(sock, channels, seconds, dt):
    end_time = time.time() + seconds
    while time.time() < end_time:
        sock.sendto(build_packet(channels), (HOST, PORT))
        time.sleep(dt)


def main():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    dt = 1.0 / RATE_HZ

    channels = [MID] * CHANNEL_COUNT
    print("[send_rc] Initial neutral phase (all channels = 1500)")
    send_for(sock, channels, seconds=1.0, dt=dt)

    channels[RC_SPI_THROTTLE] = 1000  # throttle low
    channels[RC_SPI_AUX1] = 2000  # arm switch high

    print("[send_rc] Arming with AUX1 high (throttle low)")
    send_for(sock, channels, seconds=5.0, dt=dt)

    #channels[RC_SPI_THROTTLE] = 1500  # idle throttle
    #print("[send_rc] Armed. Holding idle throttle (1500) for 5 seconds")
    #send_for(sock, channels, seconds=5.0, dt=dt)

    print("[send_rc] Gradually increasing throttle")
    for throttle in range(1000, 2000, 100):
        channels[RC_SPI_THROTTLE] = throttle
        print(f"[send_rc] Throttle -> {throttle}")
        send_for(sock, channels, seconds=1.0, dt=dt)

    print("[send_rc] Ramp complete. Holding current throttle")
    while True:
        sock.sendto(build_packet(channels), (HOST, PORT))
        time.sleep(dt)


if __name__ == "__main__":
    main()
