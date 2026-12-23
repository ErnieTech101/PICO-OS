PICO/OS MILESTONE 11: 3270 screens

You need a 3270 terminal emulator. On Windows, wx3270 is a free one
with windows and menus, and wc3270 is its plain sister. Both come from
the x3270 project: http://x3270.bgp.nu

Quick start (Hercules 3.x or 4.x, from this folder)
  1. hercules -f milestone11.cnf
  2. At the Hercules prompt, type:  ipl 120
  3. Start the emulator and connect to host  localhost , port 3270 .
     The PICO/OS welcome screen appears.
  4. At the > on the 3270, try:     list
                                    submit demo
                                    run guess
                                    log 40
     No slash is needed at a 3270.
  You may also connect first and IPL afterwards.

To keep your files from milestone 7, 8, 9 or 10 instead
  1. Copy system.disk from that folder into this one, in place of the
     one here. Keep the original as a backup.
  2. Start Hercules, then type:  ipl 00c
                                 /install
                                 /halt
                                 ipl 120
  3. Bring in the new explanations and the new GUESS:
        devinit 000c messages.txt ascii
        /load pico1.messages.text
        devinit 000c guess.deck ebcdic
        /load guess
     From milestone 7, 8 or 9, load the tools as well:
        devinit 000c copy.deck ebcdic
        /load pico1.copy.prog
        devinit 000c sort.deck ebcdic
        /load pico1.sort.prog
     From milestone 7 or 8, load demo.job too:
        devinit 000c demo.job ascii
        /load demo.job

The screen
  Line 1        the terminal, the volume, the date and the time
  Lines 3 to 22 what you typed and what PICO/OS answered. Warnings and
                errors are bright.
  Line 23       where you type
  Line 24       the keys you can use now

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
  add 0202 and 0203 to milestone11.cnf in the same way.
  PICO/OS does one thing at a time. While one terminal is running a
  command or playing GUESS, the others wait their turn with the keyboard
  locked, and so does the console. To free them, type  ext  at the
  Hercules prompt. All terminals work with the same files and owner.

The console
  The console in the Hercules window works as before, with a slash in
  front of each line. If you do not use a 3270, nothing has changed.
  A serious failure of PICO/OS itself is reported on the console only.

Messages, names and system files work as in milestone 10, jobs and
programs as in milestone 9. Their READMEs describe them.
  New here: TERMADM, Terminal Administration, with messages PTM001 to
  PTM003. PICO1.LIB is still only a name.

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
  milestone11.cnf             the Hercules configuration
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
