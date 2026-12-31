PICO/OS runs on a mainframe that you cannot touch. Hercules plays the part of six IBM machines, and each of them was once a real thing of steel, glass and noise that somebody had to carry up the stairs. This guide introduces them one at a time: what the machine was, how it worked, what PICO/OS does with it, and something to try.

No experience is needed. The chapters are short, and each one ends with a few things that experts tend to forget to mention.

**One shopping list, six machines.** The things to try belong together. You will type a short shopping list on your PC and follow it through the whole machine room: into the card reader, onto the disk, up on a terminal and out of the printer. So it is best to try them in order.

**About the choice of machines.** No computer room ever looked quite like this one. The console and the card reader are from the early 1970s, and the processor follows a design of 1990. The mix was chosen for PICO/OS because each machine is easy to understand. What this guide says about each machine is about the real one, and most of the figures come from IBM's own manuals. The drawings are simplified.

## 1 The machine room

[[svg|room|The machine that PICO/OS runs on. Each device has a number.]]

You can ask PICO/OS for the same picture in words. At a terminal, type `sysstat devices`:

[[run|sysstat devices|Every device, with its number and its IBM model]]

A PC gives a disk a letter, like C:. A mainframe gives every device a **device number** of four digits. The digits are hexadecimal, which means that after 9 come A to F. So 000C is a number like any other. It is 12.

The **type** is the model number that IBM gave the machine. People who worked with mainframes used these numbers as names, and many still do: "The 1403 is out of paper."

### The S-series: one family, sixty years

Before 1964, a company that outgrew its computer had to buy a different kind and write all its programs again. On April 7, 1964, IBM announced six computers of different sizes that could all run the same programs. The family was called System/360, after the 360 degrees of a circle, because it was meant for every kind of customer. The bet cost IBM about five billion dollars, and it paid off. The families that followed kept the promise.

| Year | Family | What was new |
| --- | --- | --- |
| 1964 | System/360 | One design for small and large machines, and the byte of 8 bits |
| 1970 | System/370 | Soon after: virtual memory, which lets a program use more memory than there is |
| 1990 | System/390 | The design ESA/390, and channels made of glass fiber |
| 2000 | zSeries | Numbers and addresses of 64 bits. Today's IBM Z machines descend from it. |

Two words are easily mixed up. **ESA/390** is an *architecture*: a book of rules that says what the machine must do. **System/390** is a family of real *machines* that follow the rules. Hercules follows the same rules, and so PICO/OS cannot tell that there is no steel around it.

### How the machines are connected

[[svg|path|The way from the processor to a disk]]

The processor is fast, and everything else is slow. So the processor does not look after the devices itself. It leaves that to helpers called **channels**. The processor hands a channel a short list of orders, such as "read block 203, and put it here in memory", and goes on with other work. The channel talks to a **control unit**, which knows how to handle one kind of device. When it is all done, the channel taps the processor on the shoulder. That tap is called an **interrupt**.

This is the real secret of the mainframe. It was seldom the fastest calculator in the world, but it could keep a great many devices busy at the same time.

### In PICO/OS

All the machines are described in one small file on your PC, `hercules.cnf` in the folder `system`. These lines are the whole room:

[[cnf]]

Each line has the number, the type, and what stands in for the machine on your PC. A disk is a file. The paper of the printer is a file, too. Moving a machine in takes one line, and nobody hurts their back.

## 2 The processor

[[svg|cpu|The processor. The drawing borrows its lights from the 1960s.|1 Indicator lights;2 The cabinet with the processor and its memory;3 A second cabinet, for channels and power]]

**What it does.** It calculates, compares and decides. Everything that PICO/OS does is done here, one small instruction after another.

### A little history

On the machines of the 1960s, rows of little lights showed what was going on inside. Operators could read them, and visitors loved them. By 1990 they were gone, but everybody still expects them, so the drawing has them.

IBM announced System/390 on September 5, 1990, with 18 new processors at once. They were sold as the ES/9000. The largest were cooled with water and cost up to 22.8 million dollars. The smallest, the Model 120, fitted in a rack in an ordinary office, and prices began at about 70,500 dollars.

| | ES/9000 Model 120 | Yours |
| --- | --- | --- |
| Announced | 1990 | 2026 |
| Memory | 16 to 256 megabytes | 16 megabytes |
| Cooling | Air | The fan in your PC |
| Price | From about $70,500 | Nothing |

Hercules does not play one particular model. But if you like to imagine yours as a real machine, the Model 120 is a good choice. Its smallest version had exactly as much memory as yours.

**Note:** The first Model 120s ran in the older System/370 way. The ESA/390 part came in the summer of 1991.

### What is inside

[[svg|inside|Three things to know about a processor]]

**Memory** is a long row of places, each with a number, its *address*. One place holds one character and is called a byte. Your machine has 16 megabytes, which is 16,777,216 bytes. That happens to be the most that a System/360 program could address in 1964.

**Registers** are like hands. The machine can only calculate with what it is holding, and it has 16 hands, numbered 0 to 15. It picks a number up from memory, works on it, and puts it back.

**The PSW**, or Program Status Word, is a bookmark with a sticky note on it. The bookmark is the address of the next instruction. The sticky note says how things are: may the machine be interrupted, is it waiting, and is it running the system or just a program? Hercules shows the PSW as 16 digits. The first 8 are the sticky note, and the last 8 are the bookmark.

### Something to try

Let PICO/OS read a PSW for you. These are digits that you might see in the Hercules window while nobody is typing:

[[run|explain psw 020A0000 800011DE|A machine that is waiting for you]]

Most of the time, your mainframe is asleep. So were the real ones, whenever there was nothing to do.

Now look at the 16 hands. A program called OOPS makes a mistake on purpose. It comes as a small deck of cards. In the Hercules window, type:

```
devinit 000c oops.deck ebcdic
/load pico1.oops.prog
/run oops
```

[[con|/run oops|The report of a program that went wrong]]

OOPS tried to write into the memory of PICO/OS. Every part of memory has a lock, and OOPS has the wrong key. The machine itself noticed it and stopped the program at once. The report shows the PSW and all 16 registers, four to a line. `Regs C` begins with register 12, because C is 12.

### Nobody told me that

- **"Storage" means memory.** IBM people have said it since the 1960s. When a manual speaks of main storage, it does not mean the disk.
- **There is no OFF instruction.** To stop, a program loads a PSW that says: wait, and let nothing interrupt. When PICO/OS does this, it leaves a code in place of the bookmark. `600D` means good.
- **The machine is said to be of type 0586** if you ask `sysstat`. That number is only what Hercules answers. It is not an IBM model.

## 3 The console: 3215

[[svg|console|A console with keyboard and printer|1 The paper, a record of everything;2 The printing part;3 The keyboard]]

**What it does.** It is where the operator sits: the person who starts the system, watches it, and stops it. Device number 0009.

### A little history

Before consoles had screens, the operator and the machine typed on the same sheet of paper. The machine printed a message, the operator typed an answer below it, and at the end of the day the paper was the diary of the computer room. If something had gone wrong in the night, the answer was somewhere in that pile.

IBM announced the 3215 in September 1970, for the middle models of System/370. Its small sister, the 3210, was built around the works of a Selectric typewriter, the one with the golf ball, and typed 15 characters a second. The 3215 was more than five times as fast. It had seven thin wires that struck the ribbon and formed each letter out of dots.

| | The real 3215 |
| --- | --- |
| Announced, withdrawn | 1970, 1982 |
| Speed | Up to 85 characters a second |
| Letters | Made of dots, 7 by 7 |
| Paper | Folded sheets with holes at the edges |

### In PICO/OS

The Hercules window is the console, and the lines that scroll by are the paper. PICO/OS keeps a diary too: it writes what happens to a log on the disk.

The console needs no password. In a real computer room, the lock was on the door. For the same reason, some commands work only here, such as `/halt` and `/adduser`.

### Something to try

Look at the diary. In the Hercules window, type:

[[con|/log 8|The last lines of the log. The > marks what somebody typed.]]

### Nobody told me that

- **Two listen at this window.** A line that begins with a slash goes to PICO/OS, the system. A line without a slash goes to Hercules, the machine. So `/list` asks the system for its files, and `ipl 120` is like pressing a button on the front of the machine.
- **You can tell who answers.** Messages that begin with HHC are from Hercules. Those that begin with P, such as PCR001I, are from PICO/OS.
- **The console is not the main terminal.** On a PC, one keyboard does everything. On a mainframe, the operator runs the machine at the console, and everybody else works at terminals.

## 4 The card reader: 3505

[[svg|reader|A card reader|1 Cards waiting to be read;2 Cards that have been read;3 Buttons and lights]]

**What it does.** It reads punched cards, one line of text from each. Device number 000C.

### A little history

Punched cards are older than computers. Herman Hollerith used them to count the people of the United States in the census of 1890. The card with 80 columns came in 1928, and it is the reason why so many screens and programs still have lines of 80 characters.

People wrote programs with a pencil and punched them into cards on a machine like a loud typewriter. They put a rubber band around the deck and handed it in at a window. Some hours later they got it back with a printed list. If there was a comma missing, they started over. And everyone dropped a deck once.

IBM brought out the 3505 in 1971. Light shone through the holes onto light-sensitive cells, one column after another.

| | The real 3505, Model B2 |
| --- | --- |
| Introduced | 1971 |
| Speed | 1,200 cards a minute, or 20 a second. The Model B1 read 800 a minute. |
| Cards waiting | Up to 3,000 |
| One card | 80 characters, 7⅜ by 3¼ inches |

### How a card holds a letter

[[svg|card|HELLO WORLD on a card. The numbers at the left are the names of the rows.]]

Every column is one character. A digit is a single hole in its own row. A letter is two holes: one at the top, which says which group of letters, and one below, which says which letter of the group.

That explains **EBCDIC**, the mainframe's alphabet, which looks so odd to people who know ASCII. In a computer each letter is a number, and in EBCDIC the number comes from the holes:

| Letters | Hole at the top | Hole below | In EBCDIC |
| --- | --- | --- | --- |
| A to I | 12 | 1 to 9 | C1 to C9 |
| J to R | 11 | 1 to 9 | D1 to D9 |
| S to Z | 0 | 2 to 9 | E2 to E9 |
| 0 to 9 | none | 0 to 9 | F0 to F9 |

Take the H of HELLO. It has holes in rows 12 and 8. Row 12 becomes C, the 8 stays 8, and in EBCDIC the letter H is C8. IBM's customers had millions of cards, and turning holes into numbers had to be simple.

### In PICO/OS

Your PC has no card reader, so Hercules makes the cards. You name a file, and each line of it becomes a card.

PICO/OS itself comes on cards, too. The file `syscore.deck` holds the heart of the system, and it would be a deck of [[ncards]] cards, about five inches high. A real 3505 would have needed 35 seconds to read it.

### Something to try

1. On your PC, open Notepad and type a shopping list:

```
Milk
Bread
Coffee
```

2. Save it as `shopping.txt` in the folder `system`, inside your PICO/OS folder.
3. In the Hercules window, put the cards into the reader. That is a job for the machine, so there is no slash:

```
devinit 000c shopping.txt ascii
```

4. Now tell PICO/OS to read them and keep them in a file for the user GUEST:

[[con|/load guest.shopping.text|Three cards went through the reader]]

If you log on with a name of your own, use it in place of `guest`, here and in the rest of the guide.

### Nobody told me that

- **A deck is used up when it has been read.** To read it again, give the `devinit` command again. The operator had to put the cards back into the reader, too.
- **Notepad files need the word** `ascii`, because Hercules must translate them to EBCDIC. A deck that is already in EBCDIC, such as the ones that come with PICO/OS, needs the word `ebcdic`.
- **Cards had a cut corner** so that one look was enough to see whether a card was upside down. And many people drew a line across the edge of the deck, at a slant, so that they could put it in order again after dropping it.

## 5 The disk: 3370

[[svg|disk|A disk unit. The disks themselves are sealed inside.|1 The device number, for the operator;2 Doors for the technician]]

**What it does.** It keeps everything when the power is off: PICO/OS itself, and all your files. Device number 0120.

### A little history

IBM built the first computer with a disk in 1956. Until then, most data was on cards and tape, and to get to the last name on a tape you had to pass all the others. A disk can go straight to any place. IBM still calls disks DASD, for direct access storage device, and people say "dazdee".

The 3370 came out in 1979. It was the first with thin-film heads, tiny magnets made in much the same way as computer chips. They flew over the disk at a height of 13 millionths of an inch. Most dust is bigger than that, so the whole works were sealed.

[[svg|arms|Inside a 3370, with four of its seven disks. They turn all the time, and the arms move the heads in and out.]]

| | The real 3370 | Yours |
| --- | --- | --- |
| Disks | Seven, 14 inches wide | A file, `system.disk` |
| Space | 571 million characters | About 2 million |
| One block | 512 characters | 512 characters |
| Blocks | 558,000 on each of its two sets of arms | 4,096 |
| To find a block | About 30 thousandths of a second | Too short to notice |

Your whole disk would fit more than 130 times on one half of a real 3370.

Thirty thousandths of a second does not sound long. But a processor that does five million instructions a second could do 150,000 of them in that time. This is why the processor does not wait for a disk, and why the interrupt was such a good idea.

### In PICO/OS

Most mainframe disks are divided into cylinders and tracks, and a program must know the shape of the disk. The 3370 is simpler. It is just a row of blocks with 512 characters each, numbered from 0. That is why PICO/OS uses it. Your own files are somewhere behind block 130, and each one is a number of blocks in a row.

### Something to try

Find your shopping list on the disk. At a terminal, or on the console with a slash, type:

[[run|listds shopping|Where the file is]]

The list is in block [[blk]]. Your number may be a different one. Take it to the Hercules window, and look at the block itself:

[[con|/read BLK|The shopping list, as the disk sees it]]

In the first column is the place in memory where PICO/OS has put the block. Then come the characters as numbers, and on the right the same characters as text. The first byte, 04, says that the line has 4 characters. Then comes D4, the letter M. It is a small thing, but this is the bottom of the system. There is nothing below it but magnetism.

### Nobody told me that

- **A mainframe calls a file a data set.** The names mean the same thing.
- **To keep a copy of everything**, stop PICO/OS with `/halt`, leave Hercules with `quit`, and copy the file `system.disk` on your PC.
- **The large system MVS never learned to use the 3370.** It wanted cylinders and tracks, and even today z/OS counts the space on its disks in them. The 3370 was for smaller machines and smaller systems, so it is in good company here.

## 6 The terminal: 3270

[[svg|terminal|A display terminal|1 The screen;2 The line with the state of the terminal, at the very bottom;3 The keyboard]]

**What it does.** It is where people work. Device numbers 0200 and up.

### A little history

IBM announced the 3270 family in 1971. It replaced decks of cards, step by step, with something that seems obvious now: you type, press a key, and see the answer. Travel agents, bank clerks and programmers looked at its green letters for the next thirty years. The hardware is gone, but its language is not. People still log on to the largest mainframes with programs that behave like a 3270.

Many people remember the 3278 of 1977. It came with screens of different sizes. Yours is a Model 3.

| | The real 3278, Model 3 |
| --- | --- |
| Announced | 1977 |
| Screen | 32 lines of 80 characters |
| Color | Green on black. For more colors you had to order a 3279. |
| Connection | A cable of its own to a control unit, the 3274, which looked after up to 32 terminals |

### How it works

[[svg|screen|The mainframe hears nothing until you press Enter]]

A PC takes notice of every key that you press. Imagine that with a thousand people at one computer, each of them tapping it on the shoulder five times a second. So the 3270 does it in another way. The mainframe sends a whole screen, like a paper form, and then forgets about you. You fill in the form. The terminal remembers what you type and moves the cursor. Only when you press Enter or a PF key does it send back what you have changed.

A form has places to write in and places to leave alone. On a 3270 these places are called **fields**, and the parts that you cannot write in are *protected*. On the screens of PICO/OS, you type after the `>` on the second line from the bottom.

### In PICO/OS

On Windows, the program wc3270 plays the terminal. It opens by itself when PICO/OS starts. For a second one, double-click `terminal.bat`.

### Something to try

First, the shopping list. Log on and type:

[[run|show shopping|From cards to the disk to the screen]]

Now see for yourself that the mainframe does not know what you type. Type `time` at the terminal, but do not press Enter. Go to the Hercules window and type `/log 5`. There is nothing about it in the log. Go back, press Enter, and ask for the log again. There it is.

### Nobody told me that

- **PF1 is F1.** The PF keys, short for program function keys, are the F keys of your PC.
- **"X Protected" at the bottom of the screen** means that you typed in a place where one cannot type. Nothing is broken. In wc3270, press Alt and R, which is the Reset key. Then press Tab, which takes the cursor to the next place where you can type. The wc3270 that comes with PICO/OS is set not to lock like this, but others do.
- **"X Wait" or "X SYSTEM"** means that the mainframe is still busy with your last Enter. Wait a moment.
- **The Enter key does not mean "new line".** It means "send".

## 7 The printer: 1403

[[svg|printer|A line printer|1 The paper;2 The window, with the printing part behind it;3 The buttons]]

**What it does.** It prints, a whole line at a time. Device number 000E.

### A little history

The 1403 came out in 1959, and it may be the best-loved machine in this guide. It was so fast, and its letters were so clean, that IBM went on selling it into the early 1980s. More than 23,000 were delivered in the United States alone. For many years, a great many bills and paychecks came out of a 1403.

PICO/OS has the Model N1, the fast one. It was also the loud one, so it had a cover that reached to the floor. A motor opened it. Old hands will tell you not to leave your coffee on top.

| | The real 1403, Model N1 |
| --- | --- |
| The first 1403 | 1959 |
| Speed | 1,100 lines a minute. That is about 16 full pages. |
| A line | 132 characters |
| Hammers | 132, one for each place in the line |
| Control unit | 2821 |

### How it works

[[svg|train|The 1403 seen from above. The letters fly past, and the hammers strike.]]

The letters were on small metal blocks that raced around in a loop, a *train*, past the ribbon and the paper. Behind the paper stood 132 hammers. The moment the right letter flew past its place, a hammer struck the paper against it. A line took about 55 thousandths of a second, and in that time every hammer had its turn.

The noise depended on what was printed. So some people wrote programs that printed nonsense, but played a tune.

### In PICO/OS

The paper is the file `printer.txt`, in the folder `printer`. You can open it with Notepad. The command `print` writes on it, and so does a job that says `SYSOUT=A`.

### Something to try

The last stop for the shopping list. At the terminal, type `print shopping`. Then open `printer.txt`:

[[paper|print shopping|The shopping list on paper. It has now been through every machine in the room.]]

For a page with a cover sheet in giant letters, type `submit paper`. In a real computer room, one printer served everybody. The big letters helped the operator to tear the pile apart and put each part in the right pigeonhole.

### Nobody told me that

- **Hercules empties the printer file each time it starts.** To keep a page, copy the file first.
- **The first character of a line was often an order to the paper**, and did not print. A 1 meant "go to a new page". You will meet this in old programs.
- **Paper with green stripes** made it easier for the eye to follow a line across 132 characters.

## 8 All together: what happens at an IPL

You know the machines now, so here is how they work together. IPL means initial program load. It is what a PC calls booting.

A mainframe that has just been switched on knows only one trick: read 24 characters from one device, and do what they say. The operator names the device. In the Hercules window, that is `ipl 120`, for the disk.

[[svg|boot|The first 24 characters of your disk]]

1. **The channel** reads 24 characters from the start of the disk into memory, at address 0. The first 8 are a PSW, a bookmark with its sticky note. The next 8 are an order for the channel, and the last 8 have room for one more.
2. **The channel** carries out the order: read the first block, all 512 characters, and put it at address 800. This block has a small program in it.
3. **The processor** takes the PSW. The bookmark says 818, so that is where it begins. The small program is running now.
4. **The small program** reads the rest of PICO/OS from **the disk** and jumps into it.
5. **PICO/OS** looks for its devices, writes to **the console** that it is there, and shows its logo on **the terminals**.

You can see the 24 characters with your own eyes. In the Hercules window, type:

[[con|/read 0|Block 0 of the disk. The first line and half of the second are the famous 24.]]

The hardware knows nothing about files or about PICO/OS. It only reads what comes first. This is why the same machine can start any system there is, and from any device.

### Something to try

Start your mainframe from cards, as people did in 1970. In the Hercules window, stop PICO/OS, fill the reader, and IPL from it:

```
/halt
devinit 000c syscore.deck ebcdic
ipl 00c
```

[[con|ipl 00c|PICO/OS has come out of the card reader]]

The second line of the answer says it: loaded from device 000C. Your files are still there, because they are on the disk. To go back to the usual way, type `/halt` and then `ipl 120`.

**Note:** Each IPL ends all sessions at the terminals. Save what you are writing first.

## 9 The machines at a glance

| Number | Machine | Year | What it plays on your PC | One thing to remember |
| --- | --- | --- | --- | --- |
| None | Processor, ESA/390 | 1990 | Hercules itself | A bookmark, a sticky note and 16 hands |
| 0009 | 3215 console | 1970 | The Hercules window | With a slash, PICO/OS. Without, Hercules. |
| 000C | 3505 card reader | 1971 | A file that you name with `devinit` | One card is one line |
| 000E | 1403 printer | 1959 | `printer.txt` | A whole line at a time |
| 0120 | 3370 disk | 1979 | `system.disk` | Numbered blocks of 512 characters |
| 0200 | 3278 terminal | 1977 | wc3270, or another 3270 program | Nothing is sent until you press Enter |

PICO/OS itself can tell you more. At any terminal, try `explain devices`, `explain interrupt`, `explain ebcdic` or `explain boot24`.

### Where the facts come from

IBM manuals: *3505 Card Reader and 3525 Card Punch Subsystem* (GA21-9124), *3370 Direct Access Storage Description* (GA26-1657), *3215 Console Printer-Keyboard Component Description* (GA24-3550), *An Introduction to the IBM 3270 Information Display System* (GA27-2739) and *ES/9000 Reference Guide* (GU20-0088). Also the history pages of IBM and of the Computer History Museum, IBM's announcement of September 5, 1990, Datapro reports, IEEE Spectrum on the 1403, and Wikipedia. Many of the old manuals can be read for free at bitsavers.org.
