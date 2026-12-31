PICO/OS was written for a mainframe, and there is probably no mainframe under your desk. Hercules takes its place. It is a program that plays the whole machine: the processor, the memory, the disk, the printer and the terminals. PICO/OS cannot tell the difference.

This guide covers the part of Hercules that a PICO/OS user meets: how to start and stop it, what its window tells you, the file that describes the machine, about a dozen commands, how to keep your files safe, and what to do when something goes wrong. Hercules can do far more, and section 13 says where to read about it.

Hercules is the work of Roger Bowler and many others, and is not a part of PICO/OS. The version here is the one that comes with PICO/OS 1.0 for Windows, SDL Hercules 4.9.1. The commands also work in other 4.x versions. The screens are real. They were made with Hercules 4.9.1 on Linux, so a few lines at the very start look different on Windows. Lines that matter only to the makers of Hercules are left out.

## 1 The machine in the window

When you double-click `pico-os.bat`, two windows open:

| Window | What it is |
| --- | --- |
| PICO/OS console | Hercules itself. On a real mainframe this was the operator's desk, where the machine was switched on, watched and stopped. |
| PICO/OS terminal | The program wc3270. It plays a 3270, the screen and keyboard where people did their work. |

This guide is about the first one. Keep it open: closing it is like pulling the plug of the mainframe.

Every part of the machine has a number, called its **device number**, and stands for something ordinary on your PC:

[[DRAWING-MACHINE]]

You will meet these numbers again in the configuration file, in commands and in messages. `ipl 120` means: start from the device with the number 0120, the disk. You can leave out zeros at the front.

**Note:** Device numbers and most other numbers in Hercules are hexadecimal: they are written with the digits 0 to 9 and the letters A to F. So after 0009 comes 000A. You never have to calculate with them.

## 2 Starting, and what the window tells you

Double-click `pico-os.bat`. (On Linux and macOS, type `sh tools/pico-os.sh`.) It does this for you:

1. It makes your own disk, `system.disk`, if this is the first time.
2. It starts Hercules with the file `hercules.cnf`, which describes the machine.
3. Hercules reads `hercules.rc` and does what is in it, as if you had typed it. There is only one command in it: `ipl 120`.
4. PICO/OS starts from the disk, and a few seconds later the terminal opens.

**IPL** stands for Initial Program Load. It is the mainframe's word for starting the operating system.

[[start|The end of a normal start]]

A lot of lines go by before these. You do not need to read them. The start went well if you see the PICO/OS lines and the `/>` at the end.

### How to read a line

| The line begins with | It comes from |
| --- | --- |
| `/` | PICO/OS |
| `HHC` and a number | Hercules. The letter after the number says how serious it is: `I` is information, `W` is a warning and `E` is an error. |
| `HHC01603I` | Hercules repeats the command that you typed |

A line that says `Previous message from function` only helps the people who write Hercules. Skip it, and read the line above it.

### The two lines at the bottom

You type after `herc =====>`. The line below it shows the processor at work:

| Part | What it means |
| --- | --- |
| `CP00` | The first processor. This machine has only one. |
| `PSW=` | The Program Status Word: what the processor is doing, and where in memory. After a stop, it says why (section 12). |
| `W` | One of the letters after the PSW. The processor is waiting. That is normal: PICO/OS has nothing to do until somebody types. |
| `instcnt` | How many instructions have been carried out since the IPL |
| `mips` | The speed, in millions of instructions per second. It rises when a program is working hard. |
| `I/O` | How often a device was used in the last second |

## 3 The slash: who gets what you type?

Two very different things listen in this window: Hercules, the machine, and PICO/OS, the system that runs on it. The first character decides who gets the line.

[[DRAWING-SLASH]]

[[slash|The first command went to Hercules, which has no LIST command. The second one went to PICO/OS.]]

If you mix them up, nothing bad happens. Hercules answers `Unknown command`, or PICO/OS tells you that the command is one for Hercules. Capitals make no difference to either of them.

At the 3270 terminal you never need a slash. Everything there goes to PICO/OS.

## 4 Stopping, and starting again

Stop the system first, and then the machine:

1. Save what you are editing, and type `logoff` at every terminal.
2. In the Hercules window, type `/halt`. PICO/OS says goodbye and stops.
3. Type `quit`. Hercules ends, and the window closes.

[[halt|After /halt. The code 600D is a small joke that you can read as "good".]]

Do not worry about the warning in the last line. The processor stopped because PICO/OS told it to.

| You want to | Type |
| --- | --- |
| Start PICO/OS again after `/halt` | `ipl 120` |
| Restart PICO/OS without closing Hercules | `/halt` and then `ipl 120` |
| End everything | `/halt` and then `quit` |

After a restart, the terminals show the logo again, and everybody has to log on.

**Note:** Hercules obeys `quit` at once and does not ask whether you are sure, even while PICO/OS is running. Files that were saved are safe, but text that is still open in the editor is lost. So make `/halt` a habit, and do not close the window with the X in its corner.

## 5 The keys

These keys save a lot of typing in the Hercules window:

| Key | What it does |
| --- | --- |
| Up arrow, down arrow | Bring back the commands you typed before. Change one if you like, and press Enter. |
| Page Up, Page Down | Look at earlier messages, and come back |
| Home, End | Go to the first or the last message, if you have typed nothing |
| Esc | Erase what you have typed. If there is nothing to erase, it shows the device screen (section 6). |
| Tab | Complete the name of a file that you began to type |
| Insert | Switch between typing over text and pushing it aside |

If new messages do not seem to appear, you may still be looking at old ones. Press End.

## 6 The device screen

Press Esc while the command line is empty, and the window turns into a picture of the whole machine. Press Esc again to go back.

[[panel|The device screen, with PICO/OS waiting for work]]

On the left is the processor: the PSW, the sixteen registers in which it calculates, and its speed. On the right are the devices, each with its number, its model and the file on your PC that it uses. `IO` counts how often a device was used. Run a program at the terminal, and watch the numbers move.

**Be careful:** There is no command line here. Every letter is a button and works at once, without Enter:

| Key | What it does |
| --- | --- |
| Esc | Go back to the messages |
| ? | Show help. Here you need Esc twice to get back to the messages. |
| P | Stop the processor. PICO/OS freezes. |
| S | Start it again |
| E | The same as the command `ext` (section 12) |
| L | IPL. It asks for the device. |
| W | Switch Hercules off. It asks Y or N. |

If you typed something by accident and the terminal does not answer any more, press S.

## 7 The configuration file, line by line

The file `hercules.cnf`, in the folder `system`, is the shopping list for the machine. Hercules reads it when it starts. It is plain text, so Notepad can open it. A line that begins with `#` is a remark.

### The machine

```
ARCHMODE  ESA/390
NUMCPU    1
MAINSIZE  16
TZOFFSET  ${PICOTZ:=-0500}
OSTAILOR  QUIET
#CNSLPORT 3271
```

| Line | What it means | Change it? |
| --- | --- | --- |
| `ARCHMODE ESA/390` | The kind of mainframe. ESA/390 is IBM's design from 1990, and PICO/OS was written for it. The Hercules manual now calls this setting ARCHLVL. Both names work. | No |
| `NUMCPU 1` | The number of processors. PICO/OS uses one. | No |
| `MAINSIZE 16` | The memory, in megabytes. It looks tiny, but is more than PICO/OS needs. The editor wants at least 4. | No need |
| `TZOFFSET` | The hours and minutes between your clock and Greenwich. `pico-os.bat` fills this in from your PC at every start. The -0500 is used only if you start Hercules by yourself. | Only then |
| `OSTAILOR QUIET` | Do not report every small event inside the machine. PICO/OS reports its own errors. The Hercules manual advises against QUIET for other systems, because it can hide useful messages. | No need |
| `CNSLPORT 3271` | The port where terminals connect. The `#` in front switches the line off, so Hercules uses 3270. | See section 8 |

### The devices

```
0009      3215-C  noprompt /
000C      3505    syscore.deck ebcdic
000E      1403    ../printer/printer.txt crlf
0120      3370    system.disk
0200      3270
0201      3270
```

Each line has the device number, the IBM model that Hercules plays, and then what the device needs to know:

| Line | What it means |
| --- | --- |
| `0009 3215-C` | The console, which was a typewriter in the 1970s. The `/` is the character that sends a line to it. `noprompt` keeps Hercules from announcing every time that the console is ready. |
| `000C 3505` | The card reader. A deck of cards with PICO/OS itself lies in it, as a spare. `ebcdic` means that the file has the mainframe's own characters and not those of a PC. |
| `000E 1403` | The printer. The two dots mean one folder up, so the paper is `printer.txt` in the folder `printer`. `crlf` ends each line the way Windows likes it. |
| `0120 3370` | The disk. All your files are inside `system.disk`. |
| `0200 3270` | A terminal. It has no file, because it waits for a terminal program to connect. |

**Do not change the numbers 0009, 000C, 000E and 0120.** PICO/OS looks for its devices there.

## 8 Changing the machine

Before you change `hercules.cnf`, stop PICO/OS and make a copy of the file. An update of PICO/OS brings a new `hercules.cnf`, so keep a note of your changes and make them again after it.

### More terminals

The machine comes with two terminals, and PICO/OS can use four. Without a free one, a new terminal shows `Connection rejected, no available 3270 device`. Add these lines below 0201:

```
0202      3270
0203      3270
```

Start PICO/OS again, and double-click `terminal.bat` for each terminal that you want.

You can also plug one in while the machine is running. This lasts until you type `quit`:

1. Ask everybody to save, and type `/halt`.
2. Type `attach 0202 3270`.
3. Type `ipl 120`. PICO/OS looks for its terminals when it starts, and finds the new one.

### Another port

A port is a numbered door through which programs reach each other. If another program already uses 3270, remove the `#` in front of `CNSLPORT 3271`. The terminal must then use the same number. The one that comes with PICO/OS always calls 3270, so you need a terminal program of your own, connected to `localhost`, port 3271. If you can, end the other program instead.

### Only this PC

Normally Hercules accepts terminals from other computers on your network too, if the firewall of your PC lets them in. If you want to allow only your own PC, add this line above the devices:

```
CNSLPORT  127.0.0.1:3270
```

127.0.0.1 is the address by which every computer calls itself.

**Note:** Never open this port to the internet. What goes between a terminal and Hercules is not encrypted, and that includes passwords.

### If you made a typing mistake

Hercules skips a line that it does not understand and tells you its number, as in `Config file[6] hercules.cnf: error processing statement`. The rest of the machine starts without it. Page Up takes you back to the message.

## 9 Cards and paper

The card reader and the printer are the doors between your PC and PICO/OS. The command `devinit` puts a new file into a device, as an operator once put a new stack of cards into the reader.

### Bring a text file from your PC

1. Save the file as plain text in the folder `system`. A line can have at most 80 characters, because a card has 80 columns.
2. Put it in the reader. `ascii` means that it has the characters of a PC.
3. Tell PICO/OS to load it. Give the full name, which begins with the name of the user:

```
devinit 000c notes.txt ascii
/load guest.notes.text
```

[[cards|A text file from the PC becomes a file in PICO/OS]]

If the file is in a folder whose name has a space in it, put quotes around the whole name: `devinit 000c "C:\My texts\notes.txt" ascii`.

The cards are read only once. To load the same file again, begin again with `devinit`. When you are done, put the spare system back: `devinit 000c syscore.deck ebcdic`. The next start of Hercules does that too.

### Take a text to your PC

Print it. Type `print notes` at the terminal, and open `printer.txt` in the folder `printer`.

**Hercules empties `printer.txt` every time it starts.** Copy the file before that if you want to keep it. Or give the printer new paper first:

```
devinit 000e ../printer/letter.txt crlf
```

From now on, everything is printed in `letter.txt`. To go back to the old paper and add to its end, use the word `append`:

```
devinit 000e ../printer/printer.txt crlf append
```

**Note:** Do not leave out `append` here. Without it, `devinit` empties a file that already exists.

## 10 The commands worth knowing

Hercules has more than two hundred commands. These are the ones that a PICO/OS user needs. Type them without a slash.

| Command | What it does |
| --- | --- |
| `ipl 120` | Start PICO/OS from the disk |
| `ipl 00c` | Start it from the cards, if the disk does not work (section 12) |
| `quit` | End Hercules. Type `/halt` first. |
| `ext` | Press the interrupt key: stop a program that does not end by itself |
| `devlist` | List all devices and the files they use |
| `devinit 000c` *file* `ascii` | Put a text file into the card reader |
| `devinit 000e` *file* `crlf` | Put new paper into the printer |
| `attach 0202 3270` | Plug in another terminal, until you type `quit` |
| `psw` | Show the Program Status Word, and what its parts mean |
| `stop`, `start` | Freeze the processor, and let it go on where it was |
| `log ../console.txt` | From now on, also write this window to a file. `log off` ends it. |
| `uptime` | How long Hercules has been running |
| `version` | Which Hercules this is |
| `help` | List all commands. `help devinit` explains one of them. |

[[devlist|DEVLIST shows the machine as it is now. Compare it with the configuration file.]]

LOG is useful when you want to show somebody what went wrong. The file has everything that appeared in the window, with the time in front.

## 11 Keep your files safe

Everything that you have in PICO/OS, every file, user and password, is in one file on your PC: `system.disk`, in the folder `system`. It is only 2 MB, so a backup takes seconds.

### Make a backup

1. Type `/halt` and then `quit`. Never copy the disk while PICO/OS is running, because the copy might catch it in the middle of a change.
2. Copy `system.disk` to another place, best to another drive or a USB stick.
3. Give the copy a name with the date, such as `system-2027-01-15.disk`.

### Go back to a backup

1. Type `/halt` and then `quit`.
2. In the folder `system`, rename `system.disk` to `system-old.disk`. Keep it until you are sure that you don't need it.
3. Copy your backup into the folder, and name it `system.disk`.
4. Start PICO/OS. It is as it was on the day of the backup.

### Good to know

| File | What it is |
| --- | --- |
| `fresh.disk` | The disk as it was when it was new. If you want to begin again, rename `system.disk`, and the next start makes a new one from it. |
| `before-upgrade.disk` | The disk as it was before your last upgrade. The next upgrade replaces it. |
| `printer.txt` | Not on the disk. Copy your printouts separately. |

**Never start PICO/OS twice from the same folder.** Hercules does not stop you, but then two machines write on one disk, and neither knows about the other.

## 12 When something goes wrong

### What you see, and what to do

| What you see | What to do |
| --- | --- |
| `Unknown command` | Was it for PICO/OS? Put a slash in front. |
| The window shows the device screen | Press Esc. |
| Nobody gets an answer | Look at the last line of the window. If the mips are high, a program is running: see below. If there is an M after the 31, as in `31M.W`, somebody stopped the processor: type `start`. |
| `Waiting for port 3270 to become free` | Another Hercules is running. The terminal goes to that one. End one of them. |
| `Connection rejected, no available 3270 device` | All terminals are taken. Close one, or add one (section 8). |
| `ipl failed: device 0:0120 not found` | The disk is missing. Look for `system.disk not found` above it, and put back your backup. |
| `disabled wait state`, not ending in 600D | PICO/OS has stopped. See below. |
| `Card: error in function access()` | The file for the reader is not there. Check the name and the folder. |
| `THE CARD READER IS EMPTY` | Do the `devinit` again before each `/load`. |
| `card image exceeds maximum 80 bytes` | A line in your text file is longer than 80 characters. |
| `THE PRINTER IS NOT READY` | The folder for the paper does not exist. Check the name in your `devinit`. |
| Hercules could not enable REXX | That is fine. It looks for a REXX for its own use. PICO/OS has one of its own. |

### A program does not end

PICO/OS does one thing at a time, so a program that never ends holds up everybody. If you started it at a terminal, wait a second and press F3. If that is not possible, type `ext` in the Hercules window. No slash: PICO/OS is busy and cannot hear you, but the machine can.

[[loop|The command /time had to wait. Its answer came only after EXT had ended the program.]]

If even `ext` does not help, use `ipl 120`. It restarts PICO/OS, and text that was not saved is lost.

### The machine has stopped

When PICO/OS cannot go on, it stops the processor and leaves a code of four characters at the end of the PSW:

| Code | What it means |
| --- | --- |
| `600D` | Good. Somebody typed `/halt`. |
| `0BAD` | A bug in PICO/OS |
| `DEAD` | The machine failed, which here means Hercules |
| `D15C` | The disk could not be read |
| `10AD` | A card could not be read |
| `C0E1`, `C0E2` | There is no console at 0009, or it reported a fault |

Write the code down, and start again with `ipl 120`. Then `/explain 0bad`, with your code, tells you more.

### The disk does not start

If `ipl 120` fails but `system.disk` is there, the part of the disk with the system may be damaged. That is what the cards are for. First copy `system.disk`, as in section 11, so that you can't make things worse. Then start from the cards, and let PICO/OS write itself to the disk again:

```
devinit 000c syscore.deck ebcdic
ipl 00c
/install
/halt
ipl 120
```

[[rescue|A damaged disk, repaired. The first part of it was erased for this test, and no file was lost.]]

INSTALL replaces only the system and leaves your files alone. If `/list` does not show your files after this, more of the disk was damaged. Then your backup is the answer.

**Note:** There is also a command `/format yes`. It erases the whole disk and does not repair anything.

## 13 Where to read more

The makers of Hercules keep its manuals at [sdl-hercules-390.github.io/html](https://sdl-hercules-390.github.io/html/). They are written for people who know mainframes, but after this guide you will find your way:

| Manual | Read it for |
| --- | --- |
| [Installation and Operation](https://sdl-hercules-390.github.io/html/hercinst.html) | The window, its keys and all commands |
| [Configuration File](https://sdl-hercules-390.github.io/html/hercconf.html) | Every setting and every device that Hercules can play |
| [Frequently Asked Questions](https://sdl-hercules-390.github.io/html/hercfaq.html) | What Hercules is, what it can run, and why |

Much of what they describe is not for PICO/OS: tapes, networks, many processors, other kinds of disks. It is for the big systems that also run on Hercules.

### On one page

| You want to | Type |
| --- | --- |
| Start | Double-click `pico-os.bat` |
| Stop | `/halt`, then `quit` |
| Restart | `/halt`, then `ipl 120` |
| Stop a program that does not end | `ext` |
| See the devices | `devlist`, or Esc |
| Load a text file | `devinit 000c notes.txt ascii`, then `/load guest.notes.text` |
| Repair the system on the disk | `ipl 00c`, `/install`, `/halt`, `ipl 120` |
| Make a backup | Stop, then copy `system.disk` |

With a slash, it goes to PICO/OS. Without one, it goes to Hercules.
