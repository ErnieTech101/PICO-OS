READ ME FIRST: PICO/OS, a small mainframe system for your PC

What you need to install first (You only need to do these once)
  1. Hercules, a free program that plays the mainframe:
        https://sdl-hercules-390.github.io/html/
     For Windows it is a zip. Unpack it, for example as C:\Hercules. Its
     page also names a Microsoft runtime that you may have to install.
  2. A 3270 terminal program. On Windows, wc3270 is a good free one:
        https://sourceforge.net/projects/x3270/
     On Linux and macOS, the same page has c3270 and x3270.
  3. This zip file, unpacked in a folder of its own. A good place is
     C:\PICO-OS

Do you already have files in an older PICO/OS install? Then go to UPGRADE below.

The first time -
  1. Double-click  pico-os.bat  (on Linux and macOS, type  sh pico-os.sh ).
     Hercules opens, and starts PICO/OS by itself. If Windows warns you
     about a file from the internet, choose More info, then Run anyway.
     This new Hercules window is the console of the machine. Leave it open.
  2. In that console window, type a forward slash, the word adduser, and
     your new user name:   /adduser myname
     A user name has at most 8 letters or digits.
  3. On the PC, double-click  terminal.wc3270 . It connects by itself.
     (On Linux and macOS, connect your terminal program to localhost,
     port 3270.) The screen shows the PICO/OS logo.
  4. Type your name and press Enter. Choose a password, and type it
     twice. For security, the password does not show.
  5. PICO/OS uses PF keys. PF1 to PF12 are simply the keys F1 to F12 on
     your PC keyboard.
  6. Look around - Try these commands:
        explain topics        what you can ask about
        list                  the files
        rexx hello            run a program
        submit diary explain  run a job, and have each step explained
        edit notes            write something. PF3 saves it.

The next time, you need only to double-click pico-os.bat and terminal.wc3270,
and enter your name and password.

To stop PICO/OS
  Type logoff at the terminal you're logged into. Then, in the Hercules
  console window type:
        /halt
        quit
  The slash sends a line to PICO/OS. Without one it goes to Hercules.

UPGRADE: from an older PICO/OS, and keep all your files
  1. In the old console window, type  /halt  and then  quit .
  2. Drag your old PICO/OS folder onto the file upgrade.bat in this folder
     (Yes, you actually drag the folder onto the upgrade.bat filename)
     (For Linux and macOS, type sh upgrade.sh and the name of the old
     folder).
  3. Wait about a minute to let all the automation complete. No need to do
     anything until you read THE UPGRADE IS DONE. PICO/OS
     is running then, and you can log on with your old password.
  Your old folder does not change, so you can always go back to it. From
  now on, start  pico-os.bat  in this folder.

If something is wrong
  pico-os.bat cannot find Hercules  Drag hercules.exe into its open Windows
                                    terminal. It remembers the place.
  The terminal says that the        PICO/OS is not running yet. Start
  machine refused the connection    pico-os.bat first, then the terminal.
  The terminal window is too tall   Open terminal.wc3270 with Notepad, and
  or too small                      change the number after model: to 2, 3 or 4
  The terminal does not connect     Is the console window open? Look there
                                    for a message about port 3270: another
                                    Hercules may be using it.
  You type, but nothing appears     Press the Tab key. It takes you to the
                                    place where you can type, after the >
  A message is not clear            Type  explain , and nothing else.

README.txt describes everything else.
