On the evening of December 21, 2026, two partners sat down to find out if a small, original mainframe operating system could be made from nothing. Seven days and two hours later, PICO/OS 1.0 was public.

One partner is **ErnieTech**, the person who had the idea, made the decisions and ran the versions on a real Windows PC. The other is **Claude**, an AI model made by Anthropic (Claude Opus 5.6). Claude wrote the code, tested it on Linux and explained it. This book is about how the two of them did it.

It is written for the curious. The first chapters need no knowledge of mainframes. The later ones show real assembler, real disk blocks and real mistakes.

**What the book is based on.** The conversations, all 21 milestones with their source and listings, the test programs and the repository. The numbers were counted again for this book. The screens are real output of PICO/OS, and the bytes were read from a real system disk.

**What it cannot tell.** The record holds what was asked, what was delivered and how it was tested. It does not hold every draft that was thrown away in between. Most of the reasons in this book were written down at the time, in a message or in a comment. The others are what the code itself shows.

Times are Eastern Time. The code is that of version 1.1, which was finished on December 31, 2026, but was not yet released when this was written.

## 1 The first evening

The first reply to ErnieTech's question was a yes: a small assembler program can start on a bare mainframe, and show a prompt, with no other system below it. With it came three ways to start. Claude recommended the quick one: write a tiny system and get it to a prompt. ErnieTech chose another one, *Map the design first*.

It was the better choice. The map came four minutes later. It was a plan in plain English, with nine small steps, and each step had to end in something that could be started and tried. That rule was kept in all the days that followed.

ErnieTech made two more decisions that evening:

- **It runs on Hercules**, the free program that turns a PC into an IBM mainframe. The first plan had two emulators. One was enough.
- **It is new.** New prompt, new name, nothing taken from any other system.

Then the steps came quickly:

| Time | What could be tried |
| --- | --- |
| 8:29 PM | The first message |
| 8:33 PM | The plan: nine steps, in ESA/390 assembler |
| 8:46 PM | Milestone 1: three punched cards that start the machine, add 1 and 2, and stop |
| 10:36 PM | ErnieTech runs it on a Windows 11 PC. It works. |
| 10:40 PM | Milestone 2: it writes a greeting on the console |
| 11:01 PM | Milestone 3: interrupts. The machine sleeps until something happens. |
| 11:09 PM | Milestone 4: a prompt that reads and answers commands |

Milestone 1 is short enough to show in full. This is all it does:

```
ENTRY    DS    0H
         MVC   PGMNEW(8),BADPSW    From now on, a bug halts with 0BAD
         L     1,IPLSID            R1 = the IPL device's identity
         LA    2,1                 A little work to prove we are alive:
         LA    3,2                 R2 = 1, R3 = 2
         AR    2,3                 R2 should now be 3
         LPSW  GOODPSW             Halt, with 600D
*
GOODPSW  DC    X'000A0000',X'0000600D'   Disabled wait: all is well
BADPSW   DC    X'000A0000',X'00000BAD'   Disabled wait: program check
```

The machine cannot print yet, so it stops with a number that can be read as a word. `600D` is good, `0BAD` is bad. Before ErnieTech got it, Claude planted a bug in a copy, to see that `0BAD` really appears. **A test that cannot fail proves nothing.** That idea comes back all through this book.

There was a mistake in the very first delivery, too. Hercules complained about the word `ARCHLVL` in its configuration. Claude had used the spelling of a newer Hercules than the one on ErnieTech's PC. It did no harm, and it taught a lesson: from then on, each milestone was tested on two versions of Hercules, 3.13 and 4.9.1.

### The questions were part of the work

Between those milestones, ErnieTech stopped and asked:

- "What does the PSW=000A0000 0000600D mean specifically?"
- "I know what IPL is, but why 00c ?"
- "where are the text responses from /HELP kept? What file?"
- "how is ipl4.asm compiled into ipl4.deck? What program is used?"

These were not interruptions. They became the plan for what PICO/OS should be: *a system that explains itself*. Today you can type `explain psw 000A0000 0000600D` at its prompt, and it answers the first question itself.

## 2 How a request became code

[[svg|loop|The loop. Every version went around it at least once.]]

No long specification was ever written. ErnieTech wrote a message, often two lines long, and something came back that could be run. What happened in between was much the same each time.

### Reading the message

First: what kind of message is it? Some ask for an answer, some for a change, and some think aloud. A question about the PSW needs a good explanation and no code at all. A complaint often needs both.

Second: what is behind it? The words describe one thing that ErnieTech saw. The cause can be wider, or somewhere else. Here are real examples:

| ErnieTech wrote | How it was understood | What came of it |
| --- | --- | --- |
| "anyone logged in can halt the system from a 3270 session. Shouldn't that be a console-only command?" | A question about one command, but behind it: who is in charge here? | First some more questions and answers. Then a logon, passwords, private files and a list of commands for the console only (milestone 14). |
| "is there a PF key to jump between the edit area and the command prompt while in EDIT ?" | There was none, and there should be one. | PF12, four minutes later. A second press goes back to the same spot. |
| "stuff like CLEAR = WIPE SCREEN. Confusing since there is no CLEAR key on a PC." | True for every key that a PC does not have. | The bottom line of every screen names F keys only (milestone 19). |
| "Instead of File Not Found it says File Belongs to Someone Else." | The program is right. The words are wrong. | The check stayed, for it stops people from guessing at names. The message became "NO SUCH FILE, OR IT IS NOT YOURS". |
| "Let's make it - PICO/SO" | Probably a slip, but it is the name of the system. | One short question. "Sorry, I meant OS". |

### Asking or deciding

Most requests leave something open. The rule was simple. If a choice is easy to change later, make it, and say which one it was. If it is ErnieTech's to make, such as a name, a password rule or anything public, ask once, and recommend an answer.

Claude's advice was often taken, and often not. The language for jobs is a good example. ErnieTech proposed TCL. Claude objected that Tcl is a well-known programming language, and proposed RCL. ErnieTech thought that name was taken as well, and proposed JAL or JML. Claude picked JML. Then ErnieTech wrote "How about PJL? Pico Job Language", and that was the best one of all.

It went the other way, too. ErnieTech named the disk part DASADM. Claude pointed out that "DAS" sounds like the disk machine and not like the files on it, so it became DSETADM.

### Who did what

| | ErnieTech | Claude |
| --- | --- | --- |
| Idea and direction | The idea, the name, the audience, what comes next | Suggestions, with reasons and with their price |
| Look and words | IBM style, black and white, plain words for newcomers, HELP texts | First drafts |
| Code | None of it by hand | All of it: assembler, scripts, test programs |
| Tests | Real Windows, a real 3270 program, the eyes of a newcomer | Everything that a script can check, on Linux |
| The last word | On everything that a user sees, and on going public | On how the inside works |

### Small steps

A request that was too big was cut into steps, and each step had to leave a system that starts. In 21 milestones, there was never one that said "nothing to see yet, wait for the next one". Two things follow from this. A fault is always in the last small step, so it is easy to find. And ErnieTech could change the plan at any point, because nothing was half done.

## 3 Seven days

[[svg|growth|Lines in the main source file at each version.]]

| Date | Version | What was new |
| --- | --- | --- |
| Dec 21 | 1 to 4 | Start, greeting, interrupts, prompt |
| Dec 22 | 5 | Time, a sleep timer, a look at memory |
| | 6 | The disk. PICO/OS installs itself and starts from there. |
| | 7 | Files with names |
| | 8 | Programs of their own, and protection against them. The name PICO/OS. |
| Dec 23 | 9 | Names such as DAVE.NOTES.TEXT, and simple jobs |
| | 10 | PICO/OS's own terms, numbered messages, EXPLAIN |
| | 11 | The 3270 terminal |
| | 12 | A full-screen editor |
| | 13 | The 1403 printer |
| | 14 | Users, passwords, private files |
| Dec 25 | 15 | Jobs that explain themselves |
| Dec 26 | 16 | REXX |
| | 17 | EXPLAIN knows about 80 mainframe words |
| | 18 | Start and upgrade with a double-click |
| | 19 | White and cyan, F keys only |
| | 20 | SYSSTAT, PROFILE, RENAME, and the name PIE |
| Dec 27 | 21 | COPY, APPEND, PERMIT, SEND, LISTDS |
| Dec 28 | 1.0 | Four trials and four candidates, then the release |
| Dec 31 | 1.1 | Messages from the network, read with LISTBC |

The dates are those on which each version was handed over.

### Three turning points

**The disk (milestone 6).** Before it, PICO/OS came out of the card reader each time, and forgot everything when it stopped. After it, it was a system that lived somewhere.

**A program that may crash (milestone 8).** From here on, not all code in the machine was trusted. Chapter 5 shows how the hardware keeps the two kinds apart.

**The terminal (milestone 11).** Until then, everything happened in the Hercules window, and each command needed a slash in front. ErnieTech's first try ended in "connection refused", because an older configuration was still running. Then it worked. ErnieTech wrote: "It really is awe inspiring to have a real mainframe OS of our very own running in a 3270 terminal." That was two days after the first question.

### How can it be so fast?

Three honest reasons. Claude writes quickly, and does not have to look up each instruction. The system is small on purpose: one user program at a time, one disk, four terminals. And the parts were built in the right order, so that each one could stand on the one before. The editor needed the terminal, the terminal needed interrupts, and interrupts came on the first evening.

## 4 From a source file to a running machine

[[svg|pipe|The way from a text file to a running system]]

### The tools

- **The assembler** is `asma.py`, a part of SATK, the Stand Alone Tool Kit by Harold Grovesteen. It is written in Python, and it is made for programs that run on a bare machine. It reads a `.asm` file and writes two others: the *image*, which is the bytes, and the *listing*, which shows for each line which bytes came of it.
- **`mkdeck.py`** is ours, and 32 lines long. It cuts the image into cards of 80 bytes. A deck is nothing more than that: a file whose length is a multiple of 80.
- **`mkprog.py`** does the same for a program such as HELLO, which is loaded by PICO/OS and not by the hardware.
- **Hercules** is the machine.

There is no compiler, no linker and no library. What is in the source file is what is in memory.

### One line of assembler, from both sides

This is the listing of milestone 1. The left part is what the machine sees, the right part is what a person writes:

```
ADDRESS   BYTES            SOURCE
00000200  D207 0068 0220   MVC   PGMNEW(8),BADPSW    From now on, a bug halts with 0BAD
00000206  5810 00B8        L     1,IPLSID            R1 = the IPL device's identity
0000020A  4120 0001        LA    2,1                 A little work to prove we are alive:
0000020E  4130 0002        LA    3,2                 R2 = 1, R3 = 2
00000212  1A23             AR    2,3                 R2 should now be 3
00000214  8200 0218        LPSW  GOODPSW             Halt, with 600D
```

Take `1A23`. `1A` means "add one register to another", and `23` says which: 2 and 3. In assembler, one line is one instruction. That is the whole secret. The hard part is not the language but keeping track of everything, because nobody else does it for you.

### The rules of the house

PICO/OS has 16 registers to work with and no safety net, so the source keeps some strict habits:

- **Every register has a job.** R14 holds the way back. R12, R13 and R15 are *base registers*, and nobody else may touch them.
- **Every routine says what it needs**, above its first line: what goes in, what comes out, and what it changes.
- **Every number has a name.** The program area is `USERMEM`, not `20000`.
- **Comments say why.** The next line of code says what. In `syscore.asm`, 1,483 of 11,245 lines are pure comment, and most of the others have a remark at the end.
- **No clever tricks.** The source is meant to be read by people.

Here is a piece of the real thing. It is the routine that puts a file on the disk:

```
*  Find a run of free blocks: start at the first one, and move past
*  each file that is in the way
...
FITNEXT  LA    9,FILELEN(,9)
         CLI   FILENAME,0
         BE    FITSKIP
         L     1,FILESTRT
         CR    1,3
         BNL   FITSKIP             This file is after our place
         AH    1,FILEBLKS
         CR    1,6
         BNH   FITSKIP             This file is before our place
         LR    6,1                 In the way: try just past it
         B     FITAGAIN
```

### The wall at 12 KB

On this machine, an instruction does not hold a full address. It holds a register and a distance of at most 4,095 bytes. So one base register makes 4 KB of code reachable. PICO/OS took one, then two, then three. With three, the core reaches 12 KB, and in milestone 11 that began to be too little.

A fourth register would have been one less to work with. So the newer parts moved out. Each one, such as the terminals or the editor, has a base of its own, and the core calls it by its address. Every large part added since then works this way. It is also why the core has a neat front half that hardly changes any more.

### How a change is made

Claude does not type a program from top to bottom each time. A change is a small Python script with pairs: this old piece of text, that new one. Before it replaces anything, the script insists that the old text occurs *exactly once*. If the source is not what the script expects, it stops. Then comes the assembler, then the deck, then the tests.

A large new part, such as REXX, begins as a file of its own. The first REXX was asked for at 10:02 on a morning, and ErnieTech could try it at 10:41.

## 5 Inside the system

### What is in the core

[[svg|parts|The core in memory, address by address. Drawn to scale.]]

The core is 56,136 bytes long, which is 702 cards. With the first card and the two of the loader, the deck has 705. A photo from any phone is about fifty times as large.

About an eighth of it is words: the HELP text and the system's messages. A system that explains itself needs them. The longer explanations are not in the core but in two files on the disk, MESSAGES.TEXT and TOPICS.TEXT. Together they are larger than the core.

### Where everything is in memory

[[con|/sysstat storage|The map of memory, drawn by PICO/OS itself. The start of each area is on the left, its end on the right.]]

The machine has 16 MB. Everything has a fixed place, decided when the source was written. There is no memory manager, and so nothing can run out, leak or be fragmented. The price is that the limits are fixed too: a text file has at most 32 KB, and the editor holds at most 10,000 lines.

Look at the column *Key*. All areas have key 0, except one.

### Asleep most of the time

[[svg|idle|What PICO/OS does all day]]

When there is nothing to do, PICO/OS loads a PSW with the wait bit on. The processor stops. It costs nothing, not even on your PC. Then a key is pressed somewhere, and the hardware puts away the current PSW and takes the one that is kept for I/O interrupts. That one points to the routine `IOINT`. It writes down what happened, switches the wait bit off *in the PSW that was put away*, and returns to it. Now PICO/OS is awake, exactly where it fell asleep.

The routine that takes the interrupt never does the work itself. It only leaves a note. The loop finds the note: is it the console? One of the terminals? The telephone line? And then it works for that one until the command is done.

So PICO/OS does one thing at a time. While a job runs, the others wait. This is its biggest simplification, and it saves hundreds of small problems: no two commands can ever change the same file at once.

### How a command is found

The line you type is cut into the first word and the rest. The first word is turned into capitals with a trick that EBCDIC makes easy: a small letter and its capital differ in one bit, `X'40'`. One instruction sets that bit, and it leaves capitals and digits as they were.

Then the word is looked up in a table with 12 bytes for each command: eight for the name and four for the address of its routine. One spare bit in that address says "console only". Protecting `halt` was a matter of one bit in one table. The hard part was the question that led to it.

### The wall around a program

[[svg|wall|How the hardware protects PICO/OS from a program]]

HELLO, GUESS, SORT and REXX are not a part of PICO/OS. They are guests, and a guest can have bugs. Two things in the hardware keep them in their place:

1. **Storage keys.** Every 4 KB page of memory has a key. The pages of PICO/OS have key 0, and the 64 KB for programs have key 8. A program runs with key 8. If it tries to write anywhere else, the hardware refuses.
2. **Problem state.** One bit in the PSW says that a program is running. In this state, the instructions that control the machine do not work. A program cannot even print on its own. It has to ask with `SVC`, the supervisor call. PICO/OS offers ten services, from "print a line" to "read a file".

The sample program OOPS exists only to prove it. It tries to write over the first bytes of PICO/OS:

[[con|/run oops|OOPS is caught. The report names the reason, the place, and all 16 registers.]]

The PSW in the report tells the story again: `0389` stands for key 8, problem state and interrupts on.

There is a second trap, and it is easy to forget. A program can ask for a service and give a *false address*: "please read a line and put it at 1000". PICO/OS itself has key 0, so the hardware would let it. That is why the routine `CHKUSER` checks every address that a program hands over.

### Messages with a number

Every message has a number, such as PDS014E. The first three letters name the part that is speaking, and the last letter says how serious it is: I for information, W for a warning, E for an error, S for severe. These four letters were ErnieTech's idea, and they fit IBM's return codes 0, 4, 8 and 12.

The idea paid for itself at once. `explain pds014e` can look the number up in a text file and say what to do next. There are 222 such explanations today, and anyone can correct one with an editor, without touching any code.

## 6 The larger pieces

### The 3270 terminal

A 3270 does not send each key. It gets a whole screen with fields, lets you type, and sends back only what you changed, when you press Enter. PICO/OS has to build that screen as a stream of bytes: `1D` starts a field, `11` goes to a place, `13` puts the cursor there. It has to ask how large each terminal is, too, because a Model 2 has 24 lines and a Model 4 has 43.

The commands know nothing of this. They call `PRINT` and `READ`, just as they did on the first evening. Those two look at one word in memory, `CURTERM`. If it is zero, they talk to the console, or else to that terminal. One switch in two routines gave every old command a new screen.

### The editor

The editor keeps each line in a slot of 88 bytes, and a second table with the *order* of the lines. To move a line, or to insert one at the top of 10,000, only the order changes. The text stays where it is.

Nothing goes to the disk until you save. If your terminal is cut off in the middle, the text stays in memory, and PICO/OS warns the next one who wants to edit. That can happen, because there is one editor for everybody.

### Jobs

A job is read twice. The first pass only checks it, and lists all its mistakes. The second one runs it, step by step. A job with a typing error in its last line never starts its first step. PJL looks like IBM's JCL, but it is far smaller: three statements, `JOB`, `EXEC` and `DD`, and a few words of its own.

### REXX

REXX is the largest program after the core: 2,889 lines. It is an ordinary guest behind the wall, with no special rights. It works in three rounds. The first takes out the comments. The second cuts the text into clauses, and notes where each `IF` and `DO` leads. The third does the clauses, one after the other.

All values are text, even numbers, as REXX wants it. Its arithmetic is decimal, the way you learned it at school, and for that it uses the decimal instructions that IBM mainframes have had since 1964. ErnieTech chose the first three programs for it: Hello World, the primes, and one that asks questions and prints a letter. All three are on the disk.

### Passwords

[[svg|hash|What happens to a password. Only the salt and the last result are stored.]]

PICO/OS never stores a password. It stores a number that is worked out from it, and there is no way back from that number. The recipe is SHA-256, a published standard, written out in assembler. It is done a thousand times over, which makes guessing a thousand times slower. The *salt* is the moment at which the password was set. It gives two people with the same password different numbers.

Is it right? For this book, the 32 bytes of the user GUEST were read from the disk, and worked out again in Python with a library that has nothing to do with PICO/OS. All 32 are the same.

This keeps an honest person honest. It does not make PICO/OS fit for the open Internet: a 3270 line is not encrypted, and the whole system is young. So the advice in the manuals is to keep it at home.

### Messages from the network

Version 1.1 can fetch short messages from a server. The plan was to use a special Hercules instruction for this. It turned out to work only in the older S/370 mode, and PICO/OS runs in ESA/390 mode. The way out was a machine from the 1960s: the IBM 2703, the box that connected mainframes with telephone lines. Hercules can play one, and send its line over the Internet.

So PICO/OS "makes a telephone call". The line is one more device that works by itself and interrupts when it is done. That is why a slow server cannot slow down anyone who is typing.

## 7 The system disk, block by block

`system.disk` is one file on your PC, 2,097,152 bytes long. To PICO/OS, it is an IBM 3370, a disk of 1979. A 3370 is an *FBA* disk, for fixed block architecture: it has no tracks and cylinders to worry about, only blocks of 512 bytes with numbers. Ours has 4,096 of them. A real one had 558,000.

### The whole disk on one page

[[svg|disk|Every block of a new system disk. Each small square is one block of 512 bytes, in 64 rows of 64.]]

This drawing was made by a program that read a real disk, the one that comes with version 1.1. The first two rows are PICO/OS itself. The next few are the files that come with it. The rest, nine tenths of the disk, is yours.

| Blocks | How many | What is there |
| --- | --- | --- |
| 0 | 1 | The boot block |
| 1 | 1 | A copy of memory from address 200: the loader's I/O routine and constants |
| 2 to 55 | 54 | The core, first part |
| 56 to 71 | 16 | The file list |
| 72 to 127 | 56 | The core, second part |
| 128 and 129 | 2 | Room for the core to grow |
| 130 to 4,095 | 3,966 | Files |

PICO/OS can tell you the same:

[[con|/disk|A new disk, as PICO/OS describes it]]

### The first 130 blocks

[[svg|sysarea|The part that is kept for the system. Block numbers are on the left.]]

Why does the file list sit in the middle of the core? Because it was there first. The drawing below shows how the plan changed. In milestone 7, the core was small, and the list began at block 64, far away from it. Two milestones later the names became longer, so the list grew downward to block 56. In milestone 12 came the editor, and the core reached the list.

[[svg|history|How the front of the disk changed. Each strip shows blocks 0 to 135.]]

The list could have moved. Instead, the *core* was cut in two, and jumps over the list. The record does not say why, but the advantage is plain: the list stays where it is on every disk that is already in use. Nobody notices, because only two places need to know: the routine that installs it, and the boot block that reads it.

The system area also had to grow, in milestone 12 and again in milestone 18, and files were in the way. `INSTALL` finds them and moves them to a free place first, by itself.

There is a neat coincidence at the end. The core may take up 112 blocks on the disk. In memory, that is exactly the space from address 1000 to address F000, where the next area begins. Both run out at the same byte.

### Block 0: how the disk starts the machine

[[svg|boot|The first bytes of block 0]]

At an IPL, the hardware reads the first 24 bytes of the disk and does what they say. It is the only thing that it can do on its own.

1. **Bytes 0 to 7** are a PSW. Its second half says where to begin: at address 818.
2. **Bytes 8 to 15** are an order for the channel. `02` is read, `000800` is where to, and `0200` is how much: 512 bytes. This reads block 0 again, all of it this time, to address 800.
3. **Bytes 16 to 23** have room for one more order. We do not need it.

Address 818 is 24 bytes into the block. So the machine jumps to the first byte after those 24, `41F00800`, and that is an instruction. The small program there has one job: to start the channel program that reads the rest.

[[svg|chain|One channel program reads the whole system. The blocks are on the left, and memory is on the right.]]

It is one request for 111 blocks, in three pieces. The orders are in the boot block, as data:

```
BTPGM    DC    X'63',...   Which blocks may we touch? 0 to 129, no writing
         DC    X'43',...   Go to block 1
         DC    X'42',...   Read 1 block to address 200
         DC    X'43',...   Go to block 2
         DC    X'42',...   Read 54 blocks to address 1000
         DC    X'43',...   Go to block 72
         DC    X'42',...   Read 56 blocks to address 7C00
```

The first order is a safety rope. It tells the disk that this program may use blocks 0 to 129, and only to read. If a bug asked for something else, the disk would refuse. PICO/OS does this each time it uses the disk.

If the reading fails, the boot program halts with `D15C`. It is meant to look like "disc".

### Blocks 56 to 71: the file list

The list is 8,192 bytes long. It has 128 places of 64 bytes. The first one is the heading, and the other 127 are for files. That is all the bookkeeping there is on the disk: no map of free blocks, no chains, no folders.

[[con|/read 56|The start of block 56: the heading, and the first two lines of entry 1]]

**The heading** begins with `FILES 02`, so that PICO/OS can tell a list from an empty disk, and this layout from an older one. After it come the owner whose name is put in front of short file names (DAVE), and the name of the disk (PICRES, for "PICO residence"). The `01` after that says that the names follow the rules of milestone 10.

**An entry** looks like this. It is the one of PICO1.HELLO.REXX, byte for byte:

[[svg|entry|One entry of the file list: 64 bytes that say everything about a file]]

| Offset | Length | What | Here |
| --- | --- | --- | --- |
| 0 | 44 | The name, filled up with blanks (`40`) | PICO1.HELLO.REXX |
| 44 | 4 | The first block | `D2`, which is 210 |
| 48 | 1 | The kind: 0 text, 1 program, 2 the core, 3 the users | 0 |
| 49 | 1 | Not used | |
| 50 | 2 | How many blocks | 1 |
| 52 | 4 | How many bytes | `3E`, which is 62 |
| 56 | 4 | When it was saved: the left half of the machine's clock | `E3CF3616` |
| 60 | 4 | Who else may read it: one byte for each of the four users | nobody |

A few of these choices have a story. The name has 44 places because MVS has 44. A place that begins with a zero byte is free. The clock counts from the year 1900, and its left half ticks about once a second (1.048576 seconds, to be exact), which is good enough for a file. And the last four bytes were empty until milestone 21. `PERMIT` moved into them, and no disk had to be converted.

### Block 210: the text itself

[[svg|text|The 62 bytes of HELLO.REXX, in block 210]]

There is no "end of line" character as on a PC. Each line begins with one byte that says how long it is. `2A` is 42, so the next 42 bytes are the first line. After it comes `12`, which is 18, and the next line. When 62 bytes are used up, the file ends. The rest of the block is zeros.

The letters are EBCDIC, IBM's own code. `C8C5D3D3D6` is HELLO.

A program looks different, because it is not made of lines. Its first 16 bytes are a heading: the word `PROGRAM1`, the length, and the place at which to start. Here are the first bytes of block 207, HELLO.PROG:

```
D7D9D6C7 D9C1D4F1 000000A0 00000010   PROGRAM1, 160 bytes, start at 10
18CF1850 18614110 C03A4100 00150A01   the first instructions
```

You can already read some of it. `0A01` is `SVC 1`: please print a line.

### Following a file, from its name to your screen

[[svg|follow|What happens when you type: show pico1.hello.rexx]]

Two reads of the disk are enough: the list, and the file. A file is always one unbroken run of blocks, so there is no need to look for its next piece. The longest file, 64 blocks, is one request.

### What is on a new disk

[[svg|files|Blocks 130 to 489 of a new disk. White is free. Dots are free as well, but still hold old text.]]

[[files]]

Two entries are special. PICO1.CORE is PICO/OS itself: it is in the list so that you can see it, but it cannot be deleted or replaced like a file. And PICO1.LOG always has 64 blocks, even if it is short. The log is written after every command, and it must never have to look for a place.

### Finding a free place

When a file is saved, PICO/OS starts at block 130 and asks: is there a file in the way? If so, it moves to just behind that file, and asks again. The first gap that is large enough wins. There is no list of free blocks that could be wrong, because the free blocks are worked out from the files each time.

A new version of a file never goes on top of the old one. This is what happened on a real disk, with a file of one block that was made once and then changed twice:

[[svg|swap|The same file, saved three times. It moves back and forth.]]

The order matters. First, the new text is written to a free place. Only then is the list written, with the new address. If the power fails in between, the list still points to the old text, and that is complete. This is the same idea that modern file systems call *copy on write*. Here it takes about ten lines.

`INSTALL` follows the same rule when it puts a new PICO/OS on the disk: the boot block is written last.

### Deleted does not mean gone

`DELETE` clears the entry in the list. It does not touch the text. The file GUEST.FIRST.REXX had been in block 199. It was deleted, and then the operator looked at the block:

[[con|/read 199|Block 199, after its file was deleted. The name is gone, the text is not.]]

The first version of nearly every file system worked like this, and many still do. It also explains the dots in the drawing above. The disk of version 1.1 was made by upgrading older ones, and the gaps still hold pieces of earlier versions.

That is why `READ` works only at the console. At a terminal, it would be a way around every password.

### Read the disk yourself

You do not need PICO/OS to read a PICO/OS disk. These lines of Python, on any PC, list every file. They are also a good test of whether this chapter is right:

```
import struct
disk = open('system.disk', 'rb').read()
for n in range(1, 128):
    entry = disk[56*512 + n*64 :][:64]
    if entry[0]:
        name = entry[:44].decode('cp037').strip()
        start, kind, blocks, size = struct.unpack('>IBxHI', entry[44:56])
        print(name, 'block', start, 'blocks', blocks, 'bytes', size)
```

`cp037` is Python's name for this EBCDIC, and `>` says that the large end of a number comes first, as on every mainframe.

## 8 Testing on Claude's side

Claude has no Windows, no keyboard and no screen. It has a Linux machine with a command line. Everything had to be tested with programs that type, read and compare.

[[svg|rig|How PICO/OS is tested without a person]]

### A script instead of an operator

Hercules can read its commands from a file. So the first tests were lists of lines such as `/time` and `/wait 5`, with a pause between them. The output went to a second file, and there it was checked.

For the terminal, there is `s3270`. It is a real 3270 emulator without a window. A script tells it to type a text, to press PF3 or to move the cursor, and then asks for the whole screen as text. So a test can log on as a user, open the editor, delete line 12, and look.

### Old tests are never thrown away

Each milestone brought its own tests, and it also had to pass those of the ones before. A change in the editor can break a job. That sounds unlikely, until it happens. A test that has once been written costs nothing to run again.

Upgrades had tests of their own. Real disks from older milestones were upgraded to the new version. Then every file on them was compared, byte for byte, with what it had been before.

### Ten thumbs on the keyboard

For the editor, Claude wrote a test that behaves like a very busy and slightly confused person. Up to 400 times in a row it does something at random: insert a line, delete ten, copy a block, scroll, type. At the same time, a small model in Python does the same to a plain list of lines. After each step, the real screen is compared with what the model expects. At the end, the file is saved, and the test reads it *directly from the disk file*, with its own few lines of code, and not through PICO/OS.

The random numbers start from a fixed seed. So if step 211 goes wrong, it goes wrong again the next time, and can be looked at in peace. This test found two small faults, and both were fixed.

### Looking for trouble

Many tests did what a user should not do:

- fill the disk until nothing fits, and then save once more
- start without a disk, with an empty one, and with a damaged one
- cut the terminal off in the middle of an edit, and in the middle of an endless REXX program
- run a program that writes where it must not, or asks for a service with a false address
- give a job every sort of mistake

For REXX, there were 40 small programs, each with the output that it must give. For the network part, there were servers that are slow, silent, or not there at all. While PICO/OS was waiting for them, a script typed commands and measured. The console never took longer than 0.06 seconds to answer, and the terminal never longer than 0.12 seconds. With the network switched off, the numbers were the same.

### The last check before a delivery

A program called `smoke.py` unpacks what a user would get, starts it, logs on, makes a file, runs a job and a REXX program, prints, and halts. It has 21 checks and takes about a minute. It was run once more for this book, and all of them passed.

### What could not be tested there

Real Windows, first of all. Claude had a stand-in: Wine, a program that runs Windows programs on Linux. It was good enough to try the `.bat` files, but it is not the real thing. The same was true for `wc3270`, the terminal program with a window. Some faults of the hardware itself, such as a machine check, cannot be caused in Hercules on purpose. So the routine for them has been read many times, and has never run.

The messages to ErnieTech said so each time: *passed here, not tried on Windows.*

## 9 Testing on ErnieTech's side

ErnieTech's PC was the first real one that every version met. A script finds what it was told to look for. ErnieTech found the rest.

### What only a person sees

- **A name in the wrong place.** After the logo had been centered, the name one had typed was stranded below it. Every test had passed, because every character was where the program had put it.
- **The green text.** It was correct, and it was hard to read next to the white. ErnieTech asked for white and cyan only.
- **"Enter = Run it".** The bottom line of the screen was meant to explain the Enter key. Below the text of a program, it seemed to promise that Enter would run *that program*. It now says "Enter = Run command".
- **The order of the instructions.** ErnieTech rewrote the page for the first start, "Mostly for clarity knowing how humans think".

### The best test of all

On December 26, ErnieTech did something that no script could have done: forgot everything, unpacked PICO/OS in a new folder, and went through it as a newcomer. Within minutes, that turned up things that no test had noticed:

1. **EXPLAIN explained the wrong thing.** Typed on its own, it explains the last message. But PICO/OS had only *one* last message for the whole system. A new user at a terminal got an explanation of something that had happened at the console. Now each terminal has its own.
2. **Files from tomorrow.** The disk had been built on a machine that ran on Greenwich time. In the evening, that is already the next day.
3. **Hercules was not found.** The script that looks for it did not look two folders up, and that is where ErnieTech had it.

None of these was a crash. They are the kind of small thing that makes a newcomer give up. ErnieTech had been there: "I simply got too confused with immenseness of it all and gave up."

### Trials and candidates

On December 28, the last day, the package went back and forth. Four trials settled how it unpacks and starts: which files are inside, how large the letters are, what the first page is called. Four candidates for 1.0 followed. Candidate 3 brought a list of five findings, and candidate 4 had them all fixed. There was one last puzzle: an older PICO/OS was still running, and the new terminal had connected to that one. When it was closed, ErnieTech wrote "Everything looks good now". That was the test that counted.

## 10 Mistakes worth remembering

Some of these were found in testing, some by reading, and some by ErnieTech. Each one left a rule behind.

### Loaded from 0009

In milestone 6, PICO/OS could start from cards or from the disk, and was to say which. It always answered 0009. That is the console.

The hardware leaves the number of the IPL device at address B8. But it uses *the same place* for every later I/O interrupt. By the time PICO/OS looked, the console had already written there. The cure is one instruction, now the first that the core carries out after setting its base registers: copy that number somewhere safe.

**The rule:** what the hardware gives you, take at once.

### The instruction that was not there

The plan for the network was based on an instruction that Hercules does have. Claude had read about it, and drawn up a plan. The first real test showed that it works only in the other mode of the machine. ErnieTech had already been given the steps for the server, and had to be told to stop after the second one.

**The rule:** test the riskiest part first, and before anyone else starts to work.

### The freeze

The telephone line is a connection with a port number on the PC. If two copies of PICO/OS ran on the same PC, both wanted the same number. The second one did not get an error. In the tests on Linux, *all of Hercules* froze, at the moment PICO/OS tried to stop the call. Nothing inside PICO/OS can cure that.

So it goes around the problem. The start script picks a number at random, and PICO/OS does not stop a call until one has ended by itself.

**The rule:** try it twice at the same time. People will.

### The line that closed the window

The terminal has a small settings file. One line in it was wrong, and the terminal program refused the whole file: the window would have flashed up and closed. Claude could not run that program, and so it read the program's source code instead, and found its own mistake there. The corrected file reached ErnieTech the same day.

**The rule:** if you cannot run it, read it.

### Still open

Honesty requires this list as well. In the REXX of PICO/OS, `LEAVE i` and `ITERATE i` do not look at the name of the loop, and act on the innermost one. And after a mistake in a job, a bare `explain` says "nothing was run". Both were found while the manuals were being written, because each example in them was really run. Both are on the list for the next version.

## 11 What was left out, and why

A small system is not a large one with a few pieces missing. Somebody has to say no. These were good ideas:

| Idea | Why not |
| --- | --- |
| Jobs in the background, with classes A, B and C | PICO/OS does one thing at a time. A queue would change the inside of nearly everything. ErnieTech: "Maybe a bit too ambitious for now." |
| Boards, chat and mail | PICO/OS is there to teach, and not to be a community. Only short messages from the operator remained. |
| Space and record formats for files, as in MVS | They are the part of MVS that confuses newcomers the most. ErnieTech still remembered it well: "Understanding files in MVS was difficult. It still is." |
| Running on the open Internet | See the part about passwords in chapter 6. |
| Folders | MVS has none either. The first part of a name is the owner. |
| "news" as a name | Too much like a PC of the 1980s. The command is called LISTBC, like the one in IBM's TSO. |

There is a pattern. ErnieTech asked for the *feeling* of a mainframe without its fine print. So the names, the messages, the job statements and the terminal are close to IBM. The rules behind them are as simple as they could be made.

## 12 Going public

The last steps had little to do with assembler:

- **A license.** ErnieTech chose MIT, which allows almost everything.
- **A clean history.** A repository remembers every change and who made it, forever. Before the release, it was built again from the beginning, so that no private address was left in it.
- **One download.** The first idea was to ask people to install Hercules and a terminal program themselves. Now both are in the package, and Hercules comes with its source, as its license asks.
- **A first user.** It was ErnieTech's idea to have a user GUEST with the password `guest` on every new system. A newcomer sees a working screen first, and meets the console later.

Version 1.0 was finished at 9:56 PM on December 28, and the page was open to everyone at 10:40 PM. The manuals followed, on the next days. Writing them was one more test: every example was run, and some of them found faults.

### In numbers

| | |
| --- | --- |
| From the first message to the public page | 7 days and 2 hours |
| Milestones | 21, then 1.0 |
| Assembler, version 1.1 | 15,422 lines, in 8 files |
| The largest file | `syscore.asm`, 11,245 lines |
| The core in memory | 56,136 bytes |
| The deck | 705 cards, a stack about 5 inches high |
| Commands | 40, and 13 of them only at the console |
| Messages with an explanation | 222 |
| Lines written by hand by ErnieTech | None of the code, and many of the words |

## 13 What the two of them would tell you

If you want to try something like this, with an AI or with a friend:

1. **Begin with a map.** Four minutes for a plan saved more than any other four minutes.
2. **Always have something that runs.** If a step cannot be tried, it is too large.
3. **Ask the simple questions.** "What does that number mean?" became the best feature of the system.
4. **Say what was not tested.** It tells the other one where to look.
5. **Break it on purpose.** A test that never fails may not be testing anything.
6. **Let a person use it.** All the scripts together did not find what ErnieTech found in one evening as a newcomer.
7. **Read what comes back.** ErnieTech was not a passenger here. The names, the words, the limits and the direction are ErnieTech's. An AI can write 11,000 lines. It cannot know what you want them for.

An operating system used to be the work of hundreds of people. PICO/OS does not replace one, and never will. But it starts on a bare machine, keeps its files, guards its memory and answers questions. And you can read all of it, down to the last byte.

## Appendix: where to look

| To see this | Look here |
| --- | --- |
| The start of everything | `source/syscore.asm`, the first 250 lines |
| The loop that waits for a key | `IDLE`, `IOINT` |
| How a file is saved | `PUTFILE` |
| The boot block | `BOOTBLK`, near the end |
| The wall around a program | `source/oops.asm`, and `SVCINT` and `CHKUSER` |
| SHA-256 in assembler | `USRHASH`, `SHABLOCK` |
| REXX | `source/rexx.asm` |
| The final check | `tests/smoke.py` |

All of this is at github.com/ErnieTech101/PICO-OS. The assembler is at github.com/s390guy/SATK, and Hercules at sdl-hercules-390.github.io.

### How the main file grew

[[table]]

Milestones 1 to 9 had one source file each, `ipl1.asm` to `ipl9.asm`. It has been called `syscore.asm` since milestone 10. A card holds 80 bytes.
