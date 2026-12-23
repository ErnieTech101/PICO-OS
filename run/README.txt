PICO/OS MILESTONE 9: file names and jobs

Quick start (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone9.cnf
  2. At the Hercules prompt, type:  ipl 120
  3. At the > prompt, type:         /list
  4. Then run the sample job:       /submit demo

To keep your files from milestone 8 (or 7) instead
  1. Copy system.disk from that folder into this one, in place of the
     one here. Keep the original: the older PICO/OS cannot read the disk
     once it has been converted.
  2. Start Hercules, then type:  ipl 00c
                                 /list
                                 /install
                                 /halt
                                 ipl 120
     Your files get full names: NOTES becomes DAVE.NOTES.TEXT, and the
     program HELLO becomes DAVE.HELLO.PROG.
  3. Bring in the new programs and the sample job:
        devinit 000c copy.deck ebcdic
        /load sys.copy.prog
        devinit 000c sort.deck ebcdic
        /load sys.sort.prog
        devinit 000c guess.deck ebcdic
        /load guess
        devinit 000c demo.job ascii
        /load demo.job

File names
  A name has parts of 1 to 8 letters or digits, with periods between,
  and up to 44 characters in all. The first part is the owner. The last
  says what the file is: TEXT, JOB or PROG. You can leave parts out:
     /show notes             DAVE.NOTES.TEXT   owner and type added
     /show demo.job          DAVE.DEMO.JOB     owner added
     /show dave.demo.job     DAVE.DEMO.JOB     used as typed
  RUN adds PROG, SUBMIT adds JOB, and the others add TEXT, except that
  LOAD adds PROG.
  RUN also looks for a program under the owner SYS, so /run copy finds
  SYS.COPY.PROG.
  /user shows the owner. /user name changes it, and the disk remembers.

The disk now has a volume serial, PICO01. LIST and DISK show it.

Jobs
  //DEMO     JOB
  //*        A comment
  //SORTIT   EXEC PGM=SORT,PARM='DOWN'
  //SYSIN    DD   *
  Lines of data, up to the /* line
  /*
  //SYSOUT   DD   DSN=DAVE.PEOPLE.TEXT
  //SHOWIT   EXEC PGM=COPY
  //SYSIN    DD   DSN=DAVE.PEOPLE.TEXT
  //SYSOUT   DD   SYSOUT=*

  JOB   names the job, and comes first.
  EXEC  runs one program. Each one is a step. PARM= is optional.
  DD    connects a name that the program uses to a file (DSN=), to the
        console (SYSOUT=*), or to lines in the job itself (*).

  PICO/OS checks the whole job before it runs any of it. If a step
  returns 8 or more, or breaks, the steps after it are skipped. A step
  that writes a file replaces any old file of that name, and does so only
  if the step ends normally. To cancel a running job, type  ext  with no
  slash.

Submitting a job
  From Notepad:   save it in this folder as, say, myjob.txt. Then
        devinit 000c myjob.txt ascii
        /submit
  From the disk:  /submit demo
  To keep a job from Notepad on the disk, use  /load myjob.job  in place
  of  /submit.  Text files work the same way:  /load notes.text
  You can also type a job in with SAVE. There you may leave out the //
  at the start of each statement.

The programs
  COPY    Copies SYSIN to SYSOUT.
  SORT    Sorts SYSIN to SYSOUT, up to 400 lines. PARM=DOWN reverses it.
          In EBCDIC, small letters come before capitals, and digits last.
  HELLO, GUESS and OOPS are from milestone 8. GUESS now reminds you about
  the slash.

New services for programs
  SVC 4   get the next line from a DD statement
  SVC 5   put a line to one
     R1 = an area: 8 bytes with the DD name, then 130 for the text.
     R0 = the length of the line. R15 comes back as 0 for good, 4 for no
     more lines, or 8 if it cannot be done.
  copy.asm shows both in use.

Halt codes
  600D  the operator typed HALT
  0BAD  a bug in PICO/OS itself: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the card loader could not read the deck
  D15C  the disk loader could not read the disk
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  ipl9.asm, ipl9.lst          PICO/OS: the source and the listing
  ipl9.deck                   PICO/OS as a 190-card IPL deck
  system.disk                 a ready-to-run disk
  milestone9.cnf              the Hercules configuration
  demo.job                    the sample job, as a text file
  copy, sort, hello,
  guess, oops                 .asm source, .lst listing, .deck cards
  mkdeck.py                   makes the IPL deck
  mkprog.py                   makes a program deck

To rebuild PICO/OS (needs Python 3 and SATK,
https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i ipl9.img -l ipl9.lst ipl9.asm
  python mkdeck.py ipl9.img ipl9.deck
To rebuild a program:
  python <SATK>/tools/asma.py -t s390 -d -i copy.img -l copy.lst copy.asm
  python mkprog.py copy.img copy.deck
