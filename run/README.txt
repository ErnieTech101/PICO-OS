PICO/OS MILESTONE 8: running programs

Quick start (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone8.cnf
  2. At the Hercules prompt, type:  ipl 120
  3. At the > prompt, type:         /list
     Two programs, HELLO and GUESS, are already on this disk.

To keep your files from milestone 7 instead
  1. Copy system.disk from your milestone 7 folder into this one, in place
     of the one here.
  2. Start Hercules, then type:  ipl 00c
                                 /install
                                 /halt
                                 ipl 120
     Your files are still there. Load HELLO and GUESS as shown below.

New commands
  /run hello              Run a program
  /run hello any text     Run it, and give it some text
  /load name              Read a program from the card reader and save it

Loading a program from cards
  devinit 000c oops.deck ebcdic       (to Hercules: put the deck in)
  /load oops                          (to PICO/OS: read it and save it)
  /run oops

The sample programs
  HELLO   Greets you, tells the time, and repeats any text you gave it.
  GUESS   A number game. Remember the / before each answer.
  OOPS    Tries to overwrite PICO/OS. The hardware stops it, and PICO/OS
          reports it and carries on.
          /run oops loop never ends. To stop it, type  ext  with no slash.
          That is the operator's interrupt key, and it stops any program.

What a program may do
  It runs at address 20000, in 64K of its own. It can change nothing
  outside that. It asks PICO/OS for services with the SVC instruction:
     SVC 0   finish. R15 = return code, 0 to 4095
     SVC 1   print a line. R1 = its address, R0 = its length (up to 130)
     SVC 2   read a line. R1 = an 80-byte area. R0 = length typed
     SVC 3   get the day, date and time. R1 = a 30-byte area
  hello.asm shows them all in use. A program can be up to 32768 bytes.

From before: HELP, ECHO, TIME, WAIT, MEM, LIST, SHOW, SAVE, DELETE,
FORMAT, DISK, READ, WRITE, INSTALL, CRASH, HALT

Halt codes
  600D  the operator typed HALT
  0BAD  a bug in PICO/OS itself: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the card loader could not read the deck
  D15C  the disk loader could not read the disk
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  ipl8.asm, ipl8.lst          PICO/OS: the source and the listing
  ipl8.deck                   PICO/OS as a 117-card IPL deck
  system.disk                 a ready-to-run disk
  milestone8.cnf              the Hercules configuration
  hello, guess, oops          .asm source, .lst listing, .deck cards
  mkdeck.py                   makes the IPL deck
  mkprog.py                   makes a program deck

To rebuild PICO/OS (needs Python 3 and SATK,
https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl8.img -l ipl8.lst ipl8.asm
  python mkdeck.py ipl8.img ipl8.deck
To rebuild a program:
  python <SATK>/tools/asma.py -t s390 -d -i hello.img -l hello.lst hello.asm
  python mkprog.py hello.img hello.deck
