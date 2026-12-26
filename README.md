# PICO/OS

**A tiny mainframe operating system, written from scratch to be understood.**

PICO/OS (Personal Interactive Control Operating System) is a hobby project for curious people. It runs on your own PC under [Hercules](https://github.com/SDL-Hercules-390/hyperion), a free program that imitates a mainframe. You start it up, log on at a 3270 terminal, edit files, run programs, submit jobs and print the results. It is small enough that you can follow what is going on.

![The PICO/OS welcome screen on a 3270 terminal](docs/images/welcome-screen.png)

> **Work in progress.** This is milestone 18, not a finished release.

## Try it

You need two free programs:

- **[Hercules](https://sdl-hercules-390.github.io/html/)**, which plays the part of the mainframe
- **A 3270 terminal emulator**, such as [wc3270](https://sourceforge.net/projects/x3270/) on Windows

Then:

1. Get a copy of this repository: choose **Code**, then **Download ZIP**, and unpack it.
2. In the `run` folder, double-click `pico-os.bat`. On Linux and macOS, type `sh pico-os.sh`. Hercules opens and starts PICO/OS by itself. This window is the console.
3. In the console, add yourself as a user, for example `/adduser anna`. The slash sends the line to PICO/OS instead of to Hercules.
4. Double-click `terminal.wc3270`. With another emulator, connect to `localhost`, port `3270`.
5. Type your user name, press Enter, and choose a password.

[run/START-HERE.txt](run/START-HERE.txt) has the same steps in more detail, and says how to upgrade and what to do when something goes wrong.

Now try these on the terminal:

| Type | What happens |
|---|---|
| `help` | Lists the commands |
| `list` | Shows the files |
| `run hello` | Runs a small program |
| `run guess` | Plays a guessing game |
| `rexx primes` | Runs a REXX program that finds prime numbers |
| `submit diary explain` | Runs a job, and explains each step |
| `edit notes` | Opens the full-screen editor on a new file |
| `explain topics` | Lists everything you can ask about, in plain words |

To stop, type `/halt` in the console, then `quit`.

Everything else is in [run/README.txt](run/README.txt): the editor, the printer, jobs, REXX, users and passwords.

**Keep it private.** PICO/OS is a learning system, not a secure one. Don't reuse a password you use elsewhere, and don't open port 3270 to the internet.

## What is here

| Folder | What it holds |
|---|---|
| [`run`](run) | Everything needed to run PICO/OS: the disk, the card decks, the Hercules configuration, the explanations and the samples |
| [`source`](source) | The assembler source, and the tools that make the card decks |
| [`tests`](tests) | Scripts that check a new version |
| [`docs`](docs) | Background reading, starting with a map of the disk |

## How it grew

PICO/OS was built one small step at a time, and each step is saved in the [history](../../commits). The first one only starts the machine, runs a few instructions and stops.

| Milestone | What it added |
|---|---|
| 1 | Start the machine, run our own code, and stop |
| 2 | Load a larger system and greet the operator |
| 3 | Handle interrupts and report errors |
| 4 | A prompt that answers commands |
| 5 | Time, timer and memory commands |
| 6 | A disk, and starting from it |
| 7 | A simple file system |
| 8 | Running programs |
| 9 | File names and jobs |
| 10 | Numbered messages, and `explain` |
| 11 | 3270 screens |
| 12 | The full-screen editor |
| 13 | The 1403 printer |
| 14 | Users, passwords and private files |
| 15 | Jobs that can explain themselves |
| 16 | A small REXX, for programs of your own |
| 17 | `explain` for words, halt codes and the PSW |
| 18 | An easy start, and an easy upgrade |

Next comes a first release that anyone can try.
