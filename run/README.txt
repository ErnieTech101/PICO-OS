MILESTONE 4: a prompt that answers commands

To run it (Hercules 3.x or 4.x, from this folder):
  1. hercules -f milestone4.cnf
  2. At the Hercules prompt, type:  ipl 000c
  3. When you see the > prompt, type a command with a / in front of it:
        /help
        /echo Hello from the operator
        /halt

Why the / ?
  Hercules and our system share one window. A line that starts with /
  goes to our system. Anything else goes to Hercules. Our system never
  sees the / itself.

Commands (capitals or small letters both work)
  HELP   Show this list
  ECHO   Repeat whatever you type after it
  CRASH  Hit a bug, to show the report
  HALT   Stop the system

A line can be up to 80 characters. Anything beyond that is ignored.

To IPL a second time, put the deck back in the reader first:
        devinit 000c ipl4.deck ebcdic
        ipl 000c

Halt codes
  600D  the operator typed HALT
  0BAD  a bug: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the loader could not read the deck
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  ipl4.asm        the assembler source
  ipl4.lst        the assembly listing
  ipl4.deck       the 27-card IPL deck, ready to run
  mkdeck.py       turns the assembled image into the deck
  milestone4.cnf  the Hercules configuration

To rebuild it (needs Python 3 and SATK, https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl4.img -l ipl4.lst ipl4.asm
  python mkdeck.py ipl4.img ipl4.deck
