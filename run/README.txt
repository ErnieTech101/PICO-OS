MILESTONE 2: load a nucleus and greet the operator

To run it (Hercules 3.x or 4.x, from this folder):
  1. hercules -f milestone2.cnf
  2. At the Hercules prompt, type:  ipl 000c
  3. You should see:
        Hello. A new system is awake.
        Loaded from device 000C
     followed by a disabled wait state with PSW 000A0000 0000600D.
     Hercules 4.x puts a / in front of each console line.
  4. Type:  quit

To IPL a second time, put the deck back in the reader first:
        devinit 000c ipl2.deck ebcdic
        ipl 000c

Halt codes
  600D  success
  0BAD  a program check: our code had a bug
  10AD  the loader could not read the deck
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  ipl2.asm        the assembler source
  ipl2.lst        the assembly listing
  ipl2.deck       the 7-card IPL deck, ready to run
  mkdeck.py       turns the assembled image into the deck
  milestone2.cnf  the Hercules configuration

To rebuild it (needs Python 3 and SATK, https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl2.img -l ipl2.lst ipl2.asm
  python mkdeck.py ipl2.img ipl2.deck
