PICO/OS MILESTONE 13: the 1403 printer

Quick start (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone13.cnf
  2. At the Hercules prompt, type:  ipl 120
  3. Connect your 3270 emulator to host  localhost , port 3270 .
  4. At the > on the 3270, try:     print demo.job
                                    submit paper
  5. Open printer.txt, in this folder, to see the paper.

To keep the files from your milestone 12 instead
  1. Copy system.disk from that folder into this one, in place of the
     one here. Keep the original as a backup. Older disks work as well.
  2. Start Hercules, then type:  ipl 00c
                                 /install
                                 /halt
                                 ipl 120
  3. Bring in the new explanations and the new sample job:
        devinit 000c messages.txt ascii
        /load pico1.messages.text
        devinit 000c paper.job ascii
        /load paper.job
     From milestone 11 or older, the help for the editor too:
        devinit 000c edithelp.txt ascii
        /load pico1.edit.text
     From milestone 7 to 10, see the README of milestone 12 for the
     programs to load again.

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

  The paper is the file printer.txt, and new pages are added at its end.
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
    your text is still there. It is lost if you HALT or IPL, or edit
    another file. If text is unsaved after a cut, EDIT warns you first.

  Limits: 80 characters in a line, 10000 lines, and 32768 bytes in a
  file. PROG files and the log cannot be edited. The editor needs a 3270
  and a machine with 4 MB of memory (milestone13.cnf gives 16).
  While someone is editing, the other terminals and the console wait.

LOGOFF
  Puts the welcome screen back, and you can close the emulator. Just
  closing it is fine as well. There are no passwords, so LOGOFF does not
  protect anything yet.

The screen
  Line 1        the terminal, the volume, the date and the time
  Lines 3 on    what you typed and what PICO/OS answered. Warnings and
                errors are bright.
  Next to last  where you type
  Last line     the keys you can use now

The keys (PF1 is F1 on most emulators, and so on)
  Enter         run the command, or send the line to a program
  PF1           help
  PF3           end the text you are typing with SAVE, give up in GUESS,
                or skip the rest at MORE...
  PF12          bring back your last command, so that you can change it
  Clear         wipe the screen
  Reset, PA1    stop a program that is running (press one, then the
                other). If your keyboard has no such keys, look for a
                keypad in the emulator's menus.

More than one terminal
  The configuration has two 3270s, 0200 and 0201. PICO/OS can use four:
  add 0202 and 0203 to milestone13.cnf in the same way.
  PICO/OS does one thing at a time. While one terminal is running a
  command, playing GUESS or editing, the others wait their turn with the
  keyboard locked, and so does the console. To free them, type  ext  at the
  Hercules prompt. All terminals work with the same files and owner.

The console
  The console in the Hercules window works as before, with a slash in
  front of each line. If you do not use a 3270, nothing has changed.
  A serious failure of PICO/OS itself is reported on the console only.

Messages, names and system files work as in milestone 10, jobs and
programs as in milestone 9. Their READMEs describe them.
  New here: PRTADM, Printer Administration, with messages PPR001 to
  PPR003, and PJL037. The core uses disk blocks 0 to 103.

Halt codes
  600D  the operator typed HALT
  0BAD  a bug in PICO/OS itself: read the report on the console
  DEAD  a machine check: the (virtual) hardware failed
  10AD  the card loader could not read the deck
  D15C  the disk loader could not read the disk
  C0E1  no console found at device 0009
  C0E2  the console reported an error

Files
  syscore.asm, .lst, .deck    the core: source, listing and IPL deck
  system.disk                 a ready-to-run disk
  milestone13.cnf             the Hercules configuration
  messages.txt                the explanations
  edithelp.txt                the help for the editor
  demo.job, paper.job         the sample jobs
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
