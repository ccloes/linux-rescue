#!/usr/bin/env python3
"""lantern-board: keeps the ferry departures board up to date.

Every 5 seconds it writes /srv/lantern/data/board.json, which the web page reads.
It also answers http://127.0.0.1:8081/ with "ok" or "stale", for checks made on the server itself.
"""
import json
import os
import threading
import time
from http.server import BaseHTTPRequestHandler, HTTPServer

DATA = "/srv/lantern/data"
BOARD = os.path.join(DATA, "board.json")
DEBUG = os.environ.get("BOARD_DEBUG") == "1"
FERRIES = [("Gull Island", 20), ("Northpoint", 35), ("Old Harbour", 50)]
last_ok = 0.0


def write_board():
    now = int(time.time())
    board = {
        "updated": now,
        "departures": [{"to": to, "leaves": now - now % (gap * 60) + gap * 60} for to, gap in FERRIES],
    }
    tmp = BOARD + ".tmp"
    try:
        with open(tmp, "w") as f:
            json.dump(board, f)
        os.replace(tmp, BOARD)  # swap the new file in, so readers never see half a file
    except OSError:
        try:
            os.unlink(tmp)
        except OSError:
            pass
        raise


class Health(BaseHTTPRequestHandler):
    def do_GET(self):
        ok = time.time() - last_ok < 20
        self.send_response(200 if ok else 503)
        self.end_headers()
        self.wfile.write(b"ok\n" if ok else b"stale\n")

    def log_message(self, *args):
        pass


def main():
    global last_ok
    print(f"lantern-board started, watchword: {os.environ.get('WATCHWORD', 'none')}", flush=True)
    server = HTTPServer(("127.0.0.1", 8081), Health)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    debug_fd = None
    if DEBUG:
        print("debug logging is ON, writing to " + DATA + "/debug.log", flush=True)
        debug_fd = os.open(DATA + "/debug.log", os.O_WRONLY | os.O_CREAT | os.O_APPEND, 0o644)
    line = b"DEBUG tide=ok lamp=ok gulls=many\n"
    while True:
        try:
            write_board()
            last_ok = time.time()
        except OSError as e:
            print(f"ERROR could not save the board: {e}", flush=True)
        if debug_fd is not None:
            try:
                for _ in range(5000):  # about 5 MB each time round
                    os.write(debug_fd, line * 32)
            except OSError as e:
                print(f"ERROR could not write the debug log: {e}", flush=True)
                try:
                    while True:  # squeeze in single lines until not one more fits
                        os.write(debug_fd, line)
                except OSError:
                    pass
        time.sleep(5)


main()
