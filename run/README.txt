PICO/OS MILESTONE 10: names and messages

Quick start (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone10.cnf
  2. At the Hercules prompt, type:  ipl 120
  3. At the > prompt, try:          /list
                                    /submit demo
                                    /run nothere
                                    /explain
                                    /log

To keep your files from milestone 7, 8 or 9 instead
  1. Copy system.disk from that folder into this one, in place of the
     one here. Keep the original as a backup.
  2. Start Hercules, then type:  ipl 00c
                                 /install
                                 /halt
                                 ipl 120
     SYS.COPY.PROG becomes PICO1.COPY.PROG, and so on. The disk becomes
     PICRES. Your own files keep their names.
  3. Bring in the explanations and the new tools:
        devinit 000c messages.txt ascii
        /load pico1.messages.text
        devinit 000c copy.deck ebcdic
        /load pico1.copy.prog
        devinit 000c sort.deck ebcdic
        /load pico1.sort.prog
     From milestone 7 or 8, load demo.job as well:
        devinit 000c demo.job ascii
        /load demo.job

Messages
  PDS010E THERE IS NO FILE DAVE.NOTES.TEXT
  PDS  the part of PICO/OS that sent it
  010  the number of the message
  E    I information, W warning, E error, S severe

  /explain pds010   says what it means and what to do
  /explain          explains the last W, E or S message
  The explanations are ordinary text, in PICO1.MESSAGES.TEXT. You can
  edit messages.txt in Notepad and load it again.
  In a job log, the letter follows the return code: I below 4, W from 4,
  E from 8, S from 12.

The parts of PICO/OS
  SYSCORE  PCR  the core: start-up, commands, programs, errors, log
  DSETADM  PDS  Data Set Administration: the disk and its files
  MEMADM   PMM  Memory Administration
  CONSADM  PCN  Console Administration
  PJL      PJL  Pico Job Language: JOB, EXEC and DD
  SYSTOOL  PTL  the system tools, COPY and SORT
  TERMADM  PTM  Terminal Administration: only a name until 3270 support

System files
  PICO1.CORE           PICO/OS itself, as /install wrote it. The system
                       protects it.
  PICO1.LOG            the system log: every command and every numbered
                       message, with the date and time. /log shows the
                       last 20 lines, and /log 50 the last 50. It keeps
                       about 32 KB and drops the oldest lines. To start a
                       new one, delete it.
  PICO1.MESSAGES.TEXT  the explanations
  PICO1.COPY.PROG
  PICO1.SORT.PROG      the tools. /run and jobs look for your own program
                       first, and then for one that begins with PICO1.
  PICO1.LIB            only a name so far, for a library of programs
  A name that begins with PICO1. is always used just as you type it.

The volume, which is the disk itself, is called PICRES.

Jobs, file names, programs and the SVC services work as in milestone 9.
Its README describes them.

Halt codes
  600D  the operator typed HALT
  0BAD  a bug in PICO/OS itself: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the card loader could not read the deck
  D15C  the disk loader could not read the disk
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  syscore.asm, .lst, .deck    the core: source, listing and IPL deck.
                              This was ipl9 in milestone 9.
  system.disk                 a ready-to-run disk
  milestone10.cnf             the Hercules configuration
  messages.txt                the explanations
  demo.job                    the sample job
  copy, sort, hello,
  guess, oops                 .asm source, .lst listing, .deck cards
  mkdeck.py                   makes the IPL deck
  mkprog.py                   makes a program deck

To rebuild the core (needs Python 3 and SATK,
https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i syscore.img -l syscore.lst
         syscore.asm                       (all on one line)
  python mkdeck.py syscore.img syscore.deck
To rebuild a program:
  python <SATK>/tools/asma.py -t s390 -d -i copy.img -l copy.lst copy.asm
  python mkprog.py copy.img copy.deck
