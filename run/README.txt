PICO/OS MILESTONE 12: the full-screen editor

You need a 3270 terminal emulator, set up as in milestone 11. Any screen
size works. A Model 4 screen (43 lines) is now used in full.

Quick start (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone12.cnf
  2. At the Hercules prompt, type:  ipl 120
  3. Connect the emulator to host  localhost , port 3270 .
  4. At the > on the 3270, try:     edit notes
     Type a line and press Enter, and so on. Press PF3 to save.
                                    show notes
                                    edit demo.job
                                    logoff

To keep your files from an older milestone instead
  1. Copy system.disk from that folder into this one, in place of the
     one here. KEEP THE ORIGINAL AS A BACKUP: once this milestone is
     installed on a disk, do not go back to an older one with that disk.
  2. Start Hercules, then type:  ipl 00c
                                 /install
                                 /halt
                                 ipl 120
  3. Bring in the new explanations and the help for the editor:
        devinit 000c messages.txt ascii
        /load pico1.messages.text
        devinit 000c edithelp.txt ascii
        /load pico1.edit.text
     From milestone 10 or older, load the new GUESS as well:
        devinit 000c guess.deck ebcdic
        /load guess
     From milestone 7, 8 or 9, the tools too:
        devinit 000c copy.deck ebcdic
        /load pico1.copy.prog
        devinit 000c sort.deck ebcdic
        /load pico1.sort.prog
     From milestone 7 or 8, demo.job too:
        devinit 000c demo.job ascii
        /load demo.job

To add PF12 to a milestone 12 you already use
  1. HALT, and close Hercules. From milestone-12-update.zip, copy
     syscore.deck and edithelp.txt over the old ones. Leave system.disk
     alone: your files are on it.
  2. Start Hercules, then type:  ipl 00c
                                 /install
                                 devinit 000c edithelp.txt ascii
                                 /load pico1.edit.text
                                 /halt
                                 ipl 120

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
  and a machine with 4 MB of memory (milestone12.cnf gives 16).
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
  add 0202 and 0203 to milestone12.cnf in the same way.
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
  New here: the editor, with messages PED001 to PED025. The core now uses
  disk blocks 0 to 103. INSTALL moves any files that are in the way.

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
  milestone12.cnf             the Hercules configuration
  messages.txt                the explanations
  edithelp.txt                the help for the editor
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
