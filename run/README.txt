MILESTONE 3: interrupt handlers and an error report

To run it (Hercules 3.x or 4.x, from this folder):
  1. hercules -f milestone3.cnf
  2. At the Hercules prompt, type:  ipl 000c
  3. The system greets you, then runs a deliberate bug and reports it:
        *** PROGRAM CHECK       0001 Not an instruction
        Failed at  0000105C
        PSW        00080000 8000105E
        Regs 0     ........ ........ 22222222 33333333
        Regs 4     44444444 55555555 66666666 77777777
        Regs 8     88888888 99999999 ........ ........
     It then halts with PSW 000A0000 00000BAD. This time, that is success.
  4. Type:  quit

Hercules prints its own trace of the bug just before our report. The two
should agree.

To IPL a second time, put the deck back in the reader first:
        devinit 000c ipl3.deck ebcdic
        ipl 000c

Halt codes
  0BAD  a bug: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the loader could not read the deck
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  ipl3.asm        the assembler source
  ipl3.lst        the assembly listing (look up 0000105C here)
  ipl3.deck       the 20-card IPL deck, ready to run
  mkdeck.py       turns the assembled image into the deck
  milestone3.cnf  the Hercules configuration

To rebuild it (needs Python 3 and SATK, https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl3.img -l ipl3.lst ipl3.asm
  python mkdeck.py ipl3.img ipl3.deck
