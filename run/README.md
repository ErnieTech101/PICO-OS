# Running PICO/OS

This folder holds everything you need to run PICO/OS on your PC. You only ever touch a few of these files, and this page tells you which ones.

<img src="../docs/images/system.svg" width="480" alt="Line drawing: a processor connected to a console, a card reader, terminals, a disk and a printer">

## Start it for the first time

On Windows, the easy way is the [release](../../../releases/latest): its `PICO-OS.zip` holds these same files, and brings Hercules and the terminal program wc3270 along.

To run the copy in this folder instead, you need [Hercules](https://sdl-hercules-390.github.io/html/), which plays the mainframe, and a 3270 terminal program such as [wc3270](https://sourceforge.net/projects/x3270/).

1. Double-click `pico-os.bat`. Hercules opens, and starts PICO/OS by itself. This window is the console of the machine. Leave it open. (On Linux and macOS, type `sh tools/pico-os.sh`.)
2. Go to the terminal window. With the release, it opens by itself after a few seconds. Otherwise, connect your terminal program to `localhost`, port `3270`.
3. Log on as the guest: type `guest` and press Enter, and then the password, `guest`, in small letters. It does not show. Now look around. There are things to try further down.
4. For files of your own, add yourself. In the console window, type `/adduser` and a name of at most 8 letters or digits, such as `/adduser myname`. Then type `logoff` at the terminal, and log on with your name. You choose a password then, and type it twice.

The next time, you need only steps 1 and 2. Then type your name and password.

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
| `print notes` | Prints it. The paper is the file `printer.txt` in the folder `printer`. |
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
| `pico-os.bat` | Starts PICO/OS on Windows, and opens a terminal |
| `terminal.bat` | Opens one more terminal on Windows |
| `upgrade.bat` | Brings your files over from an older PICO/OS, on Windows |
| `tools/pico-os.sh`, `tools/upgrade.sh` | Start and upgrade PICO/OS on Linux and macOS |
| `tools/terminal-size.bat` | Makes the letters in the terminal smaller or larger |
| `printer/printer.txt` | Everything you printed. It appears once you print something, and **Hercules empties it at each start**, so copy it first if you want to keep it. |

**The one to look after**

`system/system.disk` is the disk of your mainframe. The first start makes it, as a copy of `fresh.disk`. PICO/OS and all your own files are inside it. To make a backup, stop PICO/OS and copy this one file.

**The ones you can leave alone**

These are in the folder `system`, except where it says otherwise.

- `hercules.cnf` describes the machine, and `hercules.rc` holds the line that starts it.
- The `.deck` files are programs on punched cards. The `.job` and `.rexx` files in the folder `samples` are examples. They are already on the disk.
- `messages.txt`, `topics.txt` and `edithelp.txt` are what `explain` and the editor's help show you.
- `letters` holds the settings of the terminal, with small, medium and large letters.
- `upgrade.rc`, and `find-hercules.bat` in the folder `tools`, are helpers for the files above.

## Where to read more

- **[README-1ST.txt](README-1ST.txt)** has the first steps in more detail, how to upgrade, and what to do when something is wrong.
- **[docs/README.txt](docs/README.txt)** is the reference: every editor key, all of REXX, the job language, users and halt codes. Use it to look things up. You don't have to read it through.

**Note:** PICO/OS is for learning and not for secrets. Do not use a password that you also use elsewhere, and do not open port 3270 to the internet.
