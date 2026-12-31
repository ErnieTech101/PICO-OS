# PICO/OS

**A small IBM ESA/390 mainframe system for your PC**

*Written from scratch, to be understood by the curious*

PICO/OS stands for Personal Interactive Control Operating System. It runs in Windows or Linux on a freely available IBM mainframe emulator called [Hercules](https://github.com/SDL-Hercules-390/hyperion). It is actively being built as a labor of love by long time ‘Big Iron’ aficionado ErnieTech hand in hand with Claude Opus 5.6 Medium working the deep code and system integration.

PICO/OS lets you try your hand at mainframe operations in a friendly and unintimidating way. It is complete with all the important features but simple enough that you can have a real usable system that can tell you exactly what is going on simply by asking it to explain.

![The PICO/OS welcome screen on a 3270 terminal](docs/images/welcome-screen.png)

> **The latest release is Version 1.0.** Version 1.1 is in the making, and its files are already here. PICO/OS is a hobby project that moves forward one release at a time. It is not connected with any maker of computers or software.

## What you can do with it

- Start (or ‘boot’) a mainframe, which is called an IPL - Initial Program Load
- Log on from your PC via an emulated 3270 terminal, with your user ID and password
- Write and change files in a full-screen editor
- Run jobs that explain each step as they go
- Write programs of your own in a small REXX programming environment
- Virtually print to an output file on your PC
- Ask PICO/OS to explain a word, a message or a code - and it will!

## Getting started

On Windows, one download holds everything: PICO/OS, [Hercules](https://sdl-hercules-390.github.io/html/), which plays the mainframe, and [wc3270](https://sourceforge.net/projects/x3270/), which plays the 3270 terminal.

1. Go to the [release page](../../releases/latest) and download `PICO-OS.zip`.
2. Unpack it in a folder of its own, such as `C:\PICO-OS`.
3. Double-click `pico-os.bat`. Hercules opens, and starts PICO/OS by itself. This window is the console of the machine. Leave it open. A few seconds later, the terminal opens in a second window.
4. In the terminal window, log on as the guest: type `guest` and press Enter, and then the password, `guest`, in small letters. It does not show.
5. Look around with the commands below.
6. For files of your own, add yourself. In the console window, type `/adduser` and a name of at most 8 letters or digits, such as `/adduser myname`. Then type `logoff` at the terminal, and log on with your name. You choose a password then, and type it twice.

Hercules needs a small free package from Microsoft. If your PC does not have it yet, `pico-os.bat` tells you so and offers to get it.

**On Linux and macOS**, download the same zip. Install [Hercules](https://sdl-hercules-390.github.io/html/) and a 3270 terminal program yourself, such as [c3270 or x3270](https://sourceforge.net/projects/x3270/). Start PICO/OS with `sh tools/pico-os.sh`, and connect your terminal program to `localhost`, port `3270`.

`README-1ST.txt` in the zip has the same steps in more detail, and says how to upgrade and what to do when something goes wrong.

> The green **Code** button on this page is for people who want to read or change the source. Its zip does not bring Hercules and wc3270.

Now try these on the terminal:

| Type | What happens |
|---|---|
| `help` | Lists the commands |
| `list` | Shows the files |
| `sysstat` | Shows how the system is doing |
| `run hello` | Runs a small program |
| `run guess` | Plays a guessing game |
| `rexx primes` | Runs a REXX program that finds prime numbers |
| `submit diary explain` | Runs a job, and explains each step |
| `edit notes` | Opens the full-screen editor on a new file |
| `explain topics` | Lists everything you can ask about, in plain words |

To stop, type `/halt` in the console window, and then `quit`.

The [guide to the run folder](run/README.md) tells you what to try next and what each file is for. For looking things up, [run/docs/README.txt](run/docs/README.txt) covers the editor, the printer, jobs, REXX, users and passwords. To write jobs of your own, begin with the [PICO/OS PJL Guide](https://ernietech101.github.io/PICO-OS/pjl.html), and for programs, with the [PICO/OS REXX Guide](https://ernietech101.github.io/PICO-OS/rexx.html). The [PICO/OS Hercules Guide](https://ernietech101.github.io/PICO-OS/hercules.html) is about running the machine itself, and the [PICO/OS Hardware Guide](https://ernietech101.github.io/PICO-OS/hardware.html) tells the story of the IBM machines that it plays. [The Editor](https://ernietech101.github.io/PICO-OS/editor.html), a chapter of the User’s Guide, shows how to write and change text.

How did it come into existence? [How PICO/OS Was Made](https://ernietech101.github.io/PICO-OS/made.html) tells the whole story: the first evening, the assembler, the system disk block by block, the tests and the mistakes.

**Note:** PICO/OS is for learning and not for secrets. Do not use a password that you also use elsewhere, and do not open port 3270 to the internet.

## What is here

| Folder | What it holds |
|---|---|
| [`run`](run) | Everything needed to run PICO/OS: the disk, the card decks, the Hercules configuration, the explanations and the samples |
| [`source`](source) | The assembler source, and the tools that make the card decks |
| [`release`](release) | The script that makes the zip files of a release |
| [`tests`](tests) | Scripts that check a new version |
| [`docs`](docs) | The website with the PJL Guide, the REXX Guide and the editor chapter, and a map of the disk |
| [`manual`](manual) | The text of the PJL Guide, the REXX Guide and the editor chapter, and the scripts that make their pages |

## How it grew

Before its first release, PICO/OS was built in small steps called milestones. Each one is saved in the [history](../../commits). The first one only starts the machine, runs a few instructions and stops.

| Milestone | What it added |
|---|---|
| 1 | Start the machine, run a first program, and stop |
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
| 19 | Only the keys F1 to F12, two calm colors, and plainer messages |
| 20 | `sysstat`, to look inside the machine, and PIE, the name of the 3270 side |
| 21 | Copying and sharing files, messages to other users, and a better `help` |

Milestone 21, with a few finishing touches, became Version 1.0. From here on, the version number tells what a release is: 1.0.1 would only repair things, and 1.1 will bring something new.

Coming in Version 1.1: `listbc` lists messages from the people who make PICO/OS, which it fetches from a server without ever making you wait. `/network off` turns that off.

## License

PICO/OS is shared under the [MIT License](LICENSE). You may use it, change it and pass it on, as long as you keep the copyright notice. Hercules and wc3270 come along in the release, unchanged. They are separate projects with licenses of their own.
