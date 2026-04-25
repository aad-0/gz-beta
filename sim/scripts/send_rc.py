#!/usr/bin/env python3
"""Simple RC packet sender for Betaflight SITL UDP port 9004."""

import socket
import struct
import time

HOST = "127.0.0.1"
PORT = 9004
RATE_HZ = 50
MID = 1500


def build_packet(channels):
    payload = struct.pack("<d", time.time())
    payload += struct.pack("<16H", *channels)
    return payload


def main():
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    dt = 1.0 / RATE_HZ

    channels = [MID] * 16
    channels[2] = 1100  # throttle low
    channels[4] = 2000  # arm

    print("[send_rc] Arming phase")
    for _ in range(RATE_HZ * 2):
        sock.sendto(build_packet(channels), (HOST, PORT))
        time.sleep(dt)

    channels[2] = 1500  # hover-ish throttle
    channels[5] = 2000  # autopilot aux high
    print("[send_rc] Autopilot phase")
    while True:
        sock.sendto(build_packet(channels), (HOST, PORT))
        time.sleep(dt)


if __name__ == "__main__":
    main()
