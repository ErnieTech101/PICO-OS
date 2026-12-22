MILESTONE 1: IPL, run our own code, and halt

To run it (Hercules 3.x or 4.x, from this folder):
  1. hercules -f milestone1.cnf
  2. At the Hercules prompt, type:  ipl 000c
  3. Look for:  a disabled wait state with PSW 000A0000 0000600D
     600D means our code ran to the end. 0BAD would mean it hit a bug.
  4. Type:  gpr     GR02 should be 00000003, the sum our code worked out.
  5. Type:  quit

Files
  ipl1.asm        the assembler source
  ipl1.lst        the assembly listing
  ipl1.deck       the 3-card IPL deck, ready to run
  mkdeck.py       turns the assembled image into the deck
  milestone1.cnf  the Hercules configuration

To rebuild it (needs Python 3 and SATK, https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl1.img -l ipl1.lst ipl1.asm
  python mkdeck.py ipl1.img ipl1.deck
