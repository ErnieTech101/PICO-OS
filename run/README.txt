MILESTONE 7: a simple file system

First time (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone7.cnf
  2. At the Hercules prompt, type:  ipl 00c
  3. At the > prompt, type these, one at a time:
        /install
        /format yes
        /halt
  4. Now boot from the disk:        ipl 120

From then on, ipl 120 is all you need. Your files stay on the disk.

File commands
  /save notes       Type in a file. Each : is asking for a line. Start every
                    line with / as usual. A line that is just /. ends it.
  /list             List your files, with sizes and dates
  /show notes       Print a file
  /delete notes     Delete a file
  /format yes       Start again with an empty disk (this erases every file)

File names can be 1 to 16 characters, with no blanks. Capitals and small
letters are treated the same. Saving under an existing name replaces that
file. The disk can hold 127 files, each up to 32768 bytes.

From before: HELP, ECHO, TIME, WAIT, MEM, DISK, READ, WRITE, INSTALL,
CRASH, HALT. WRITE now refuses to touch a block that belongs to a file.

If you want to keep using your milestone 6 disk
  Copy its system.disk into this folder in place of the blank one, then
  follow the same steps. Text you put there with WRITE stays readable with
  READ until a file is saved over that block.

How the disk is laid out
  Blocks 0-16     the system
  Blocks 17-63    spare, for the system to grow
  Blocks 64-71    the file list
  Blocks 72-4095  files

Halt codes
  600D  the operator typed HALT
  0BAD  a bug: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the card loader could not read the deck
  D15C  the disk loader could not read the disk
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  ipl7.asm        the assembler source
  ipl7.lst        the assembly listing
  ipl7.deck       the 98-card IPL deck
  system.disk     a blank disk
  mkdeck.py       turns the assembled image into the deck
  milestone7.cnf  the Hercules configuration

To rebuild it (needs Python 3 and SATK, https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl7.img -l ipl7.lst ipl7.asm
  python mkdeck.py ipl7.img ipl7.deck
