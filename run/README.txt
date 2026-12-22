MILESTONE 6: disk, and IPL from disk

First time (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone6.cnf
  2. At the Hercules prompt, type:  ipl 00c
  3. At the > prompt, type:         /install
  4. Then:                          /halt
  5. Now boot from the disk:        ipl 120

From then on, ipl 120 is all you need, as often as you like. There is no
deck to put back in the reader.

New commands
  /disk                  Describe the disk
  /write 100 Some text   Fill block 100 with the text, then blanks
  /read 100              Show the first 128 bytes of block 100
  /install               Copy the running system to the disk

Block numbers are in decimal. Blocks 0 to 63 are kept for the system, and
WRITE will not touch them. READ puts the whole block at address A000, so
/mem A000 100 shows its first half and /mem A100 100 the rest.

From before: HELP, ECHO, TIME, WAIT, MEM, CRASH, HALT

The disk is the file system.disk: 4096 blocks of 512 bytes, or 2 MB. It
starts out blank. Whatever you write stays there when Hercules is closed.
Unzipping this package again would replace it with a blank one.

What INSTALL writes
  Block 0       24 IPL bytes and a disk loader
  Block 1       memory from address 200
  Blocks 2-12   the nucleus, from address 1000

Halt codes
  600D  the operator typed HALT
  0BAD  a bug: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the card loader could not read the deck
  D15C  the disk loader could not read the disk
  C0E1  no console found at device 0009
  C0E2  the console reported an error

An IPL from a disk that has no system on it fails with a message from
Hercules. IPL from the card reader and use /install first.

Files
  ipl6.asm        the assembler source
  ipl6.lst        the assembly listing
  ipl6.deck       the 71-card IPL deck
  system.disk     the blank disk
  mkdeck.py       turns the assembled image into the deck
  milestone6.cnf  the Hercules configuration

To rebuild it (needs Python 3 and SATK, https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl6.img -l ipl6.lst ipl6.asm
  python mkdeck.py ipl6.img ipl6.deck
