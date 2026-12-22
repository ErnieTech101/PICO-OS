MILESTONE 5: time, timer and memory commands

To run it (Hercules 3.x or 4.x, from this folder):
  1. hercules -f milestone5.cnf
  2. At the Hercules prompt, type:  ipl 000c
  3. When you see the > prompt, type a command with a / in front of it.

New commands
  /time            Show the day, date and time
  /wait 5          Sleep for 5 seconds (1 to 60), using the timer interrupt
  /mem 0 80        Show memory: address, then length, both in hex
  /mem 1837        With no length, you get 64 bytes

From before: HELP, ECHO, CRASH, HALT

Things worth looking at with MEM
  /mem 0 80        Low memory. The old PSWs are at 18 to 3F, and the new
                   ones at 58 to 7F.
  /mem 1837 100    The text of the HELP command

MEM shows at most 256 bytes (100 in hex) at a time. If you ask for memory
that does not exist, the system says so and carries on. Hercules also
prints its own trace of the program check, which is normal.

Time zone
  milestone5.cnf has TZOFFSET -0500, for US Eastern Standard Time. Change
  it to -0400 while daylight saving time is on.

To IPL a second time, put the deck back in the reader first:
        devinit 000c ipl5.deck ebcdic
        ipl 000c

Halt codes
  600D  the operator typed HALT
  0BAD  a bug: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the loader could not read the deck
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  ipl5.asm        the assembler source
  ipl5.lst        the assembly listing
  ipl5.deck       the 47-card IPL deck, ready to run
  mkdeck.py       turns the assembled image into the deck
  milestone5.cnf  the Hercules configuration

To rebuild it (needs Python 3 and SATK, https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl5.img -l ipl5.lst ipl5.asm
  python mkdeck.py ipl5.img ipl5.deck
