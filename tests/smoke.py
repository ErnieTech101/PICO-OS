"""Start the PICO/OS in the run folder and check that it works.

Usage: python3 tests/smoke.py

Needs Hercules 3.x and s3270. Works on a copy, so run/ is not changed.
"""
import os
import re
import shutil
import socket
import subprocess
import sys
import tempfile
import threading
import time
from pathlib import Path

# Another folder, such as an unpacked release, may be given
RUN = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "run"
CONFIG = "hercules.cnf"

# What to type at the terminal, and what the screen must then show
STEPS = [
    ("guest", "Type your password"),
    ("guest", "PUS025I"),
    ("logoff", "PTM012I"),
    ("anna", "PASSWORD"),
    ("tiger", None),
    ("tiger", "ANNA"),
    ("listbc", r"NEW .*A TEST"),
    ("network off", "PUS"),              # for the console
    ("list", r"PICO1\.CORE"),
    ("explain pus001", "PUS001"),
    ("run hello", "Hello from a program"),
    ("submit diary explain", None),
    ("rexx primes 25", r"\b23\b"),
    ("save notes", None),
    ("My first file", None),
    (".", None),
    ("show notes", "My first file"),
    ("print notes", None),
    ("disk", r"PDS049I \d+ BLOCKS ARE FREE, ABOUT \d+ KB"),
    ("copy notes more", "PDS044I"),
    ("append notes more", "1 LINE ADDED TO THE END OF ANNA.MORE.TEXT"),
    ("show guest.nothing.text", "PUS015E NO SUCH FILE"),
    ("load notes", "PUS018E"),          # so does this
    ("submit", "PDS011E"),
    ("halt", r"P[A-Z]{2}\d{3}E"),       # only the console may do this
]


# What the server for the network messages answers
MESSAGES = """PICO/OS NETWORK MESSAGES
MESSAGE 1 2027-01-01 A TEST
 Hello.
END
"""


def serve(server):
    """Play the server of the network messages. It never sees the real one."""
    text = MESSAGES.encode("cp037").replace(b"\x25", b"\x15")
    while True:
        try:
            call = server.accept()[0]
        except OSError:
            return
        request = b""
        while not request.endswith(b"\n"):      # it comes a byte at a time
            request += call.recv(500) or b"\n"
        call.sendall(b"\x02" + text + b"\x03")
        call.close()


class Terminal:
    def __init__(self, port):
        self.process = subprocess.Popen(
            ["s3270", "-model", "4"], text=True, errors="replace",
            stdin=subprocess.PIPE, stdout=subprocess.PIPE)
        for _ in range(30):
            if self.send("Connect(localhost:%d)" % port)[1]:
                break
            time.sleep(0.5)
        else:
            sys.exit("FAILED: cannot connect a 3270")
        self.send("Wait(5,InputField)")

    def send(self, action):
        self.process.stdin.write(action + "\n")
        self.process.stdin.flush()
        lines = []
        while True:
            line = self.process.stdout.readline().rstrip("\n")
            if line in ("ok", "error", ""):
                return lines, line == "ok"
            lines.append(line.removeprefix("data: "))

    def enter(self, text):
        self.send("Clear()")
        time.sleep(0.5)
        self.send('String("%s")' % text)
        self.send("Enter()")
        time.sleep(1)
        return "\n".join(self.send("Ascii()")[0])


def free_port():
    with socket.socket() as s:
        s.bind(("localhost", 0))
        return s.getsockname()[1]


def main():
    failures = 0
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder) / "run"
        shutil.copytree(RUN, work)
        work = work / "system"
        shutil.copy(work / "fresh.disk", work / "system.disk")
        (work / "../printer").mkdir(exist_ok=True)
        port = free_port()
        server = socket.create_server(("127.0.0.1", 0))
        threading.Thread(target=serve, args=(server,), daemon=True).start()
        config = (work / CONFIG).read_text()
        changed = re.sub(r"(?m)^CNSLPORT.*\n", "", config)
        # It must come before the devices
        changed = "CNSLPORT %d\n" % port + changed
        # A release from before 1.1 has no telephone line
        changed = re.sub(r"rhost=\S+ rport=\S+", "rhost=127.0.0.1 rport=%d"
                         % server.getsockname()[1], changed)
        (work / CONFIG).write_text(changed)
        (work / "start.rc").write_text(
            "ipl 120\npause 3\n/adduser anna\npause 66\n"
            "/halt\npause 2\nquit\n")
        with open(work / "console.log", "w") as log:
            hercules = subprocess.Popen(
                ["hercules", "-d", "-f", CONFIG], cwd=work,
                env={**os.environ, "HERCULES_RC": "start.rc",
                     "PICOLINE": str(free_port())},
                stdin=subprocess.DEVNULL, stdout=log,
                stderr=subprocess.STDOUT)
            terminal = None
            try:
                time.sleep(6)
                terminal = Terminal(port)
                for text, expected in STEPS:
                    screen = terminal.enter(text)
                    if expected is None:
                        continue
                    good = re.search(expected, screen)
                    print("ok    " if good else "FAILED", text)
                    if not good:
                        failures += 1
                        print(screen)
                hercules.wait(timeout=60)
            finally:
                hercules.kill()
                if terminal:
                    terminal.process.kill()
        for name, expected in (("../printer/printer.txt", "My first file"),
                               ("console.log", "600D")):
            good = expected in (work / name).read_text(errors="replace")
            print("ok    " if good else "FAILED", name)
            if not good:
                failures += 1
                print((work / name).read_text(errors="replace")[-3000:])
    print("All passed" if not failures else "%d failed" % failures)
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
