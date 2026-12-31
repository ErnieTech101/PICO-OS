PICO/OS VERSION 1.1

To begin, or to upgrade from an older PICO/OS, read README-1ST.txt. It is
short. This file is the place to look things up.

The commands for files, in short. HELP lists all commands.
  APPEND adds one text to the end of another: APPEND TODAY DIARY
  COPY makes a copy of a file: COPY NOTES OLDNOTES
  LISTDS tells all about one file: LISTDS NOTES
  PERMIT lets another user read one of your files: PERMIT NOTES ANNA READ
  SEND puts a message on the screen of someone else: SEND ANNA 'Lunch?'
  LISTBC lists the messages from the people who make PICO/OS
  HELP LIST tells more about the command LIST, and so on
  LIST takes a pattern, such as  LIST DAVE.*  or  LIST *.TEXT

How it starts
  pico-os.bat starts Hercules in the folder system, with the file
  hercules.cnf, which describes the machine. Then Hercules types what is in
  hercules.rc. That is one line:  ipl 120
  If you would rather type it yourself, delete hercules.rc.
  A few seconds later a terminal opens. For another one, double-click
  terminal.bat. On Linux and macOS, tools/pico-os.sh starts Hercules only.

  The first start makes system.disk, your own disk, as a copy of
  fresh.disk. From then on, all your files are in system.disk. To keep a
  copy of them somewhere safe, copy that one file while PICO/OS is stopped.

  pico-os.bat uses the Hercules in the folder hercules. If there is none, it
  looks in the folders around this one, then on the PATH, and then in
  folders with Hercules in their name. To use another one, put the full name
  of its hercules.exe in a file called hercules-path.txt in the folder
  system.

  The time zone comes from your PC. If you start Hercules by yourself, look
  at TZOFFSET in hercules.cnf.

How the upgrade works
  upgrade.bat and tools/upgrade.sh copy your old system.disk into the
  folder system. After an update, the disk is there already. The disk that
  was in the folder before is kept as before-upgrade.disk.
  Then Hercules types what is in upgrade.rc: it IPLs from the cards, puts
  the new core on the disk with /install, IPLs from the disk, and loads
  the new messages, topics, programs and samples. You could type all of
  it yourself. The disk that came in the zip stays as fresh.disk.
  It works with every PICO/OS disk since milestone 8, from before the first
  release.

  If you changed a file whose name begins with PICO1, the new one takes
  its place. Your own files, users and passwords stay.

Messages from the network
  Ten seconds after it starts, and then every three hours, PICO/OS looks on
  a server for new messages. A line at logon says if there are any, and
  LISTBC shows them. Nobody has to wait for this. It sends nothing about
  you, but the server can see your Internet address, as with every web page.
  To stop it, type  /network off  in the Hercules window.
  /network  tells how the last call went.

EXPLAIN
  EXPLAIN TOPICS                    the list of what you can ask
  EXPLAIN IPL                       a word: the machine, files, terminals,
                                    jobs, and every command
  EXPLAIN PCR002                    a message, by its number
  EXPLAIN 600D                      a halt code
  EXPLAIN PSW 000A0000 0000600D     the 16 digits that Hercules shows,
                                    read out for you
  EXPLAIN                           your last warning or error since you
                                    logged on, or else the list of topics.
  It works on the console, at a 3270, and as a command in REXX and jobs.
  The texts are in PICO1.TOPICS.TEXT. You can add words of your own: change
  topics.txt on your PC and load it again. Keep an empty line before each
  word, and begin the word in the first column. It has at most 8 letters.

Who gets what you type: Hercules or PICO/OS?
  The Hercules window serves both. The slash decides.
     /list  /help  /halt            with a slash: to PICO/OS, the system
     ipl 120                        without: to Hercules, the machine
     devinit 000c notes.txt ascii
     ext
     quit
  If you type  /ipl 120  by mistake, PICO/OS now tells you whose command it
  is. /help lists the Hercules commands that you need, below its own.
  Without the slash, Hercules may answer a PICO/OS command with an error
  of its own, which begins with HHC. At a 3270 you never need a slash.

REXX, for programs of your own
  Write one:         edit hello2.rexx
  Run it:            rexx hello2
  With some text:    rexx primes 25
  REXX looks for your own program first, then for one of PICO1. To change
  a sample, begin with  show pico1.primes.rexx  and type in your own.
  Capitals make no difference, except inside quotes.

  A first program
        /* Between these signs is a remark */
        SAY 'What is your name?'
        PULL name
        IF name = '' THEN name = 'STRANGER'
        DO 3
           SAY 'Hello,' name
        END

  Talking and listening
     SAY 'Hello' name            write a line on the screen
     PRINT 'Hello' name          write a line on the paper. This one is our
                                 own: other REXXes do not have it. The
                                 paper comes out when the program ends.
     PULL x                      read a line, in capitals
     PULL first second rest      a word for each, and the last one gets
                                 what is left. A period skips a word.
     ARG x                       what was typed after the program's name
     PARSE PULL x                like PULL, but leave the small letters
     PARSE ARG x                 like ARG, the same way
     PARSE VAR y first rest      cut the text of y into words

  Remembering
     total = 5                   total is a variable. One that has no
                                 value yet stands for its own name.
     name.1 = 'ANNA'             a list. With i = 1, name.i is name.1
     count. = 0                  the whole list begins at 0

  Calculating
     + - * /                     10/4 is 2.5
     %  //                       10%4 is 2, and 10//4 is 2, what is left
     **                          2**10 is 1024
     A result has up to 15 digits, and that of a division 9.

  Putting texts together
     'a' 'b'                     with a blank:     a b
     'a' || 'b'                  without:          ab

  Deciding
     IF x > 3 THEN SAY 'big'
     ELSE SAY 'small'
     Compare with  =  \=  >  <  >=  <=   and combine with  &  (and),
     |  (or) and  \  (not). A 1 means true and a 0 means false.
     SELECT
        WHEN x = 1 THEN SAY 'one'
        WHEN x = 2 THEN SAY 'two'
        OTHERWISE SAY 'many'
     END
     More than one instruction after THEN goes between DO and END.

  Repeating
     DO 10                       ten times
     DO i = 1 TO 10              i counts. Add  BY 2  for bigger steps.
     DO WHILE x < 5              as long as it is true
     DO UNTIL x = 5              until it is true, but at least once
     DO FOREVER                  until LEAVE
     LEAVE ends the loop. ITERATE goes on with the next round. Each DO
     ends with END.

  Parts of a program
     CALL part                   do what follows the label  part:  until
                                 RETURN. It shares all variables.
     EXIT 4                      the end, with return code 4

  Functions
     LENGTH(x)  WORDS(x)  WORD(x,2)  POS('a',x)
     LEFT(x,5)  RIGHT(x,5)  SUBSTR(x,2,3)  STRIP(x)  COPIES('-',20)
     UPPER(x)  REVERSE(x)  DATATYPE(x)
     ABS(n)  MIN(a,b)  MAX(a,b)  TRUNC(n,2)  RANDOM(1,6)
     DATE()  TIME()

  Commands
     'LIST'                      a line in quotes is a PICO/OS command.
     'SHOW NOTES'                Then RC is its return code: 0 if it went
     IF RC = 8 THEN ...          well, 4 for a warning, 8 for an error.
     Without quotes it often works too, but quotes are safer: in this
     way  'PRINT NOTES'  is the command and  PRINT notes  is a line.
     Not SUBMIT, EDIT, LOGOFF, PASSWORD or HALT.

  Finding a mistake
     TRACE ON shows each line just before it is done. TRACE OFF ends it.
     If something is wrong, you see the line and a message such as
     PRX022E. EXPLAIN tells you more about it.
     Does it go on for ever? Wait a second, then press PF3. On the
     console, type  ext  at the Hercules prompt.

  In a job
     //STEP1 EXEC PGM=REXX,PARM='PRIMES 25'

  What it cannot do yet: read and write files, and call functions that
  you wrote yourself. A line has at most 80 characters: end it with a comma
  to go on in the next. A program has at most 16384 characters.

PJL, the job language
  A job is a list of steps. PICO/OS does them one after the other, while
  you wait. There are three statements. The // in front is optional.
     //NAME  JOB                       the first line of every job
     //NAME  EXEC ...                  a step
     //NAME  DD   ...                  a file or printer for that step
     //*  anything                     a remark

  What a step does
     EXEC PGM=SORT                     run a program
     EXEC PGM=HELLO,PARM='Good day'    the same, and give it some text
     EXEC CMD='DELETE NOTES'           do a command, as if you typed it.
                                       Not SUBMIT, EDIT, LOGOFF, PASSWORD
                                       or HALT.
  When it does it. Without WHEN=, it is OK.
     EXEC PGM=TIDY,WHEN=OK             only if all went well so far
     EXEC PGM=RESCUE,WHEN=FAILED       only if a step before it failed
     EXEC CMD=TIME,WHEN=ALWAYS         in any case
     A step has failed if it returned a code of 8 or more, or was cut
     short. A command that ends in an E message returns 8, and one that
     ends in a W message returns 4. If the operator stops a job with
     ext, no other step runs.

  Where its data comes from, and goes to
     DD DSN=NOTES                      your file NOTES. If the program
                                       writes to it, the old text goes.
     DD DSN=NOTES,APPEND               the same, but new lines are added
                                       at the end
     DD SYSOUT=*                       the screen
     DD SYSOUT=A                       the printer
     DD *                              the lines that follow, up to /*

  Three ways to run it
     SUBMIT DIARY                      run it
     SUBMIT DIARY EXPLAIN              run it, and explain each step
     SUBMIT DIARY CHECK                look for mistakes, but run nothing

Users
  Only the console decides who the users are. There can be four.
     /adduser anna     Anna chooses a password at the first logon. That
                       should be soon: until then, anyone who types the
                       name can choose it.
     /deluser anna     Anna is out at once. The files stay.
     /users            Who may log on, who has a password, who is on
  Somebody forgot the password? DELUSER, then ADDUSER again.
  A new PICO/OS has one user already: GUEST, with the password guest, for a
  first look. GUEST is one of the four. Everybody knows that password, so
  type  /deluser guest  if other people can reach your PICO/OS. An upgrade
  keeps the users that you have, and does not bring the guest.

  At a 3270
     PASSWORD          choose another password
     PROFILE           who you are, your files, and your last logon
     COPY old new      make a copy of a file, under another name
     APPEND from to    add a text to the end of one of your files
     RENAME old new    give one of your files another name
     LISTDS name       all about one file, also who may read it
     PERMIT name anna READ     let Anna read one of your files. With NONE,
                       you take that back.
     SEND anna 'text'  a message to Anna, to OPERATOR, or to ALL
     LOGOFF            the next person has to log on again. The same
                       happens if you just close the emulator.

What users can do
  Your own files      Read, change and delete. Their names begin with your
                      user name, such as ANNA.NOTES.TEXT.
  PICO1 files         Read and run, not change. The log and the list of
                      users cannot be read either.
  Files of others     Nothing. LIST does not even show them. But if the
                      owner gives you a PERMIT, you can read that file.
  The same rules hold for SHOW, EDIT, PRINT, RUN, REXX and inside jobs.

What only the console can do
  HALT FORMAT INSTALL WRITE READ MEM LOG CRASH ADDUSER DELUSER USERS
  The console is the Hercules window. It needs no password, and it can use
  every file. There, USER still sets whose files you mean when a name does
  not say. The log now shows who typed each command.

How safe is it?
  PICO/OS never keeps a password, only a number worked out from it with
  SHA-256, a published method, used a thousand times over. But whoever can
  open system.disk or the Hercules window on the PC can get at
  everything, and what goes between the 3270 and Hercules is not
  encrypted. Do not use a password that you also use elsewhere, and do not
  open port 3270 to the internet.

The printer
  PRINT NOTES prints DAVE.NOTES.TEXT. Every page has a heading with the
  name of the file, the date, the time and the page number, and holds 58
  lines of up to 132 characters. PROG files cannot be printed.

  A job prints when a DD statement says SYSOUT=A:
        //SYSOUT   DD   SYSOUT=A
  SYSOUT=* still means your screen. The first page of a job that prints
  has the name of the job and the owner in large letters, so that you can
  find it in the pile. What a program wrote is printed when its step
  ends, also if the program failed.

  The paper is the file printer.txt in the folder printer. New pages are
  added at its end.
  HERCULES EMPTIES IT EVERY TIME HERCULES STARTS. To keep a printout, copy
  printer.txt to another name before you start Hercules again. An IPL
  does not empty it. Between two pages is a form feed character. Notepad shows
  it as a small symbol. A word processor starts a new page there. Use a
  fixed-width font and landscape paper if you print it on a real printer.

The editor
  EDIT NOTES opens DAVE.NOTES.TEXT, or starts it if it does not exist.
  Move the cursor and type over the text. Your emulator's Insert key
  makes room inside a line. Nothing reaches the disk until you save.

  Keys
    Enter        take in what you typed
    PF1          help
    PF3          save and end
    PF5, PF6     find the next one, change the next one
    PF7, PF8     up and down
    PF10, PF11   show columns 1 to 72, or 9 to 80
    PF12         jump from the text to the > line, and back

  Line commands: type these over a line number, then press Enter
    I            insert a line below. Type on it and press Enter, and the
                 next one opens. Enter on an empty one stops it.
    D  R         delete, repeat
    C  M         copy, move. Also mark the place: A for after a line, or
                 B for before it.
    I5 D3 C10    a number means so many lines
    DD RR CC MM  a block: on its first line and on its last line. You can
                 scroll in between.

  On the line that begins with >
    FIND word              capitals make no difference
    CHANGE old new         the next one only
    CHANGE old new ALL     every one. Quotes hold blanks: 'two words'
    SAVE  END  CANCEL      save, save and end, end without saving
    TOP  BOTTOM  120       go to the first, the last, or line 120
    RESET                  forget line commands that are not finished
    HELP                   the same as PF1

  If something goes wrong
    After CANCEL, or if the terminal is cut off, type EDIT with no name:
    your text is still there, after you log on again. It is lost if
    PICO/OS is halted or IPLed, or if you edit another file. If text is
    unsaved after a cut, EDIT warns you first.

  Limits: 80 characters in a line, 10000 lines, and 32768 bytes in a
  file. PROG files and the log cannot be edited. The editor needs a 3270
  and a machine with 4 MB of memory (hercules.cnf gives 16).
  While someone is editing, the other terminals and the console wait.

The screen
  Line 1        the terminal, the volume, who is logged on, the date and
                the time
  Lines 3 on    what you typed and what PICO/OS answered. Warnings and
                errors are bright.
  Next to last  where you type
  The colors are cyan, and white for headings and for what you type.
  Last line     the keys you can use now

The keys: PF1 to PF12 are F1 to F12 on your PC
  Enter         run the command, or send the line to a program
  PF1           help
  PF3           end the text you are typing with SAVE, give up in GUESS,
                skip the rest at MORE... , or stop a program that is
                running. PICO/OS listens for that after a second.
  PF4           clear the screen
  PF12          bring back your last command, so that you can change it
  The old keys Clear and PA1 still work, if your emulator has them.

More than one terminal
  The configuration has two 3270s, 0200 and 0201. PICO/OS can use four:
  add 0202 and 0203 to hercules.cnf in the same way.
  PICO/OS does one thing at a time. While one terminal is running a
  command, playing GUESS or editing, the others wait their turn with the
  keyboard locked, and so does the console. To free them, type  ext  at the
  Hercules prompt.

The console
  The console in the Hercules window works as before, with a slash in
  front of each line.
  A serious failure of PICO/OS itself is reported on the console only.

Good to know about the system
  At each IPL, message PCR001I tells you which version you have, and PUS019I
  tells you if nobody can log on yet.
  The sample jobs belong to PICO1, so that everyone can run them. Like
  RUN and REXX, SUBMIT first looks for a job of your own. To change a
  sample, look at it with  show pico1.demo.job  and type in your own.
  The core uses disk blocks 0 to 129. It has room to grow.

Halt codes: the last four digits of the PSW when the machine stops
  600D  good: somebody typed HALT, and all is well
  0BAD  bad: a bug in PICO/OS itself. Read the report on the console.
  DEAD  dead: the machine, here Hercules, failed
  10AD  load: a card of the deck could not be read
  D15C  disc: the disk could not be read
  C0E1  console 1: there is no console at device 0009
  C0E2  console 2: the console reported a fault
  EXPLAIN 0BAD, and so on, says what to do.

Files
  pico-os.bat                 start PICO/OS, and a terminal (Windows)
  terminal.bat                open one more terminal (Windows)
  upgrade.bat                 bring your files from an older PICO/OS, or
                              finish an update (Windows)
  README-1ST.txt              the first steps, and how to upgrade
  LICENSE.txt                 what you may do with PICO/OS

  In the folder system
  system.disk                 your disk, with all your files. The first
                              start makes it.
  fresh.disk                  the disk as it was when it was new
  syscore.deck                the core, as an IPL deck
  hercules.cnf                the machine: the Hercules configuration
  hercules.rc, upgrade.rc     what Hercules types for you
  terminal.wc3270             the settings of the terminal. The first
                              terminal makes it.
  letters                     the same settings, with small, medium and
                              large letters
  messages.txt                what EXPLAIN says about messages
  topics.txt                  what EXPLAIN says about words
  edithelp.txt                the help for the editor
  rexx                        REXX itself: .deck cards
  copy, sort, hello,
  guess, oops                 programs: .deck cards

  In the other folders
  printer                     printer.txt, the paper of the printer
  samples                     the sample jobs (.job) and REXX programs
  docs                        this file
  tools                       terminal-size.bat changes the letters of the
                              terminal. pico-os.sh and upgrade.sh are for
                              Linux and macOS. find-hercules.bat helps the
                              other .bat files.
  hercules, wc3270            the two programs of other makers, for
                              Windows, each with its own license, and a
                              note that says where its source is
  source                      *.asm, the assembler source of the core and
                              the programs, and *.lst, their listings.
                              mkdeck.py and mkprog.py make the decks.

To rebuild the core, from the folder source (needs Python 3 and SATK,
https://github.com/s390guy/SATK):
  python <SATK>/tools/asma.py -t s390 -d -i syscore.img -l syscore.lst
         syscore.asm                       (all on one line)
  python mkdeck.py syscore.img ../system/syscore.deck
To rebuild a program:
  python <SATK>/tools/asma.py -t s390 -d -i copy.img -l copy.lst copy.asm
  python mkprog.py copy.img ../system/copy.deck
