# Running PICO/OS

This folder holds everything you need to run PICO/OS on your PC. You only ever touch a few of these files, and this page tells you which ones.

<img src="../docs/images/system.svg" width="480" alt="Line drawing: a processor connected to a console, a card reader, terminals, a disk and a printer">

## Start it for the first time

You need [Hercules](https://sdl-hercules-390.github.io/html/), which plays the mainframe, and a 3270 terminal program such as [wc3270](https://sourceforge.net/projects/x3270/).

1. Double-click `pico-os.bat`. Hercules opens, and starts PICO/OS by itself. This window is the console of the machine. Leave it open. (On Linux and macOS, type `sh pico-os.sh`.)
2. In the console window, add yourself. Choose a name of at most 8 letters or digits: `/adduser myname`
3. On the PC, double-click `terminal.wc3270`. (With another terminal program, connect to `localhost`, port `3270`.)
4. Type your name and press Enter. Choose a password, and type it twice. It does not show.

The next time, you need only steps 1 and 3. Then type your name and password.

## Two windows

| | Window | What it is for |
|---|---|---|
| <img src="../docs/images/console.svg" width="120" alt="Drawing of a typewriter on a desk"> | **The console**, in the Hercules window | Starting, stopping and adding users. Put a slash in front of a line that is meant for PICO/OS, such as `/list`. |
| <img src="../docs/images/terminal.svg" width="120" alt="Drawing of a display terminal and keyboard"> | **The terminal**, in wc3270 | Everything else. Here you never need a slash. |

## Things to try at the terminal

| Type | What happens |
|---|---|
| `help` | Lists the commands. `help copy` tells more about one of them. |
| `list` | Shows the files |
| `sysstat` | Shows how the system is doing |
| `profile` | Shows who you are, and your files |
| `run guess` | Plays a guessing game |
| `edit notes` | Opens the editor. Type something, then press F3 to save it. |
| `show notes` | Shows what you wrote |
| `print notes` | Prints it. The paper is the file `printer.txt` in this folder. |
| `rexx letter` | Asks you some questions, then prints a letter |
| `submit diary explain` | Runs a job, and explains each step |

**Lost?** Type `explain` after a message you don't understand. Type `explain topics` to see all the words you can ask about.

## Stop it

Type `logoff` at the terminal. Then type these two lines in the console window:

```
/halt
quit
```

## The files

**The ones you use**

| File | What it does |
|---|---|
| `pico-os.bat`, `pico-os.sh` | Start PICO/OS, on Windows or on Linux and macOS |
| `terminal.wc3270` | Opens a terminal on Windows |
| `upgrade.bat`, `upgrade.sh` | Bring your files over from an older PICO/OS |
| `printer.txt` | Everything you printed. It appears once you print something, and **Hercules empties it at each start**, so copy it first if you want to keep it. |

**The one to look after**

`system.disk` is the disk of your mainframe. PICO/OS and all your own files are inside it. To make a backup, stop PICO/OS and copy this one file.

**The ones you can leave alone**

- `hercules.cnf` describes the machine, and `hercules.rc` holds the line that starts it.
- The `.deck` files are programs on punched cards. The `.job` and `.rexx` files are samples. They are already on the disk.
- `messages.txt`, `topics.txt` and `edithelp.txt` are what `explain` and the editor's help show you.
- `find-hercules.bat` and `upgrade.rc` are helpers for the files above.

## Where to read more

- **[START-HERE.txt](START-HERE.txt)** has the first steps in more detail, how to upgrade, and what to do when something is wrong.
- **[README.txt](README.txt)** is the reference: every editor key, all of REXX, the job language, users and halt codes. Use it to look things up. You don't have to read it through.

**Note:** PICO/OS is for learning and not for secrets. Do not use a password that you also use elsewhere, and do not open port 3270 to the internet.
