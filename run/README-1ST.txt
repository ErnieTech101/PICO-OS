READ ME FIRST: PICO/OS, a small mainframe system for your PC

What you need (You only need to do this once)
  On Windows, everything is in this zip file. Unpack it in a folder of its
  own. A good place is  C:\PICO-OS  (please use a name without spaces).
  It brings two free programs of other makers along: Hercules, which plays
  the mainframe, and wc3270, which plays the 3270 terminal.
  Hercules needs a small free package from Microsoft, the Visual C++ 2008
  runtime. Many PCs have it already. If yours does not, pico-os.bat tells
  you so, and offers to get it.
  The source of Hercules is free for everyone: hercules/README-PICO-OS.txt
  says where it is.

  On Linux and macOS, install these two yourself:
     Hercules:  https://sdl-hercules-390.github.io/html/
     c3270 or x3270:  https://sourceforge.net/projects/x3270/

Do you already have files in an older PICO/OS install? Then go to UPGRADE below.

The first time -
  1. Double-click  pico-os.bat  (on Linux and macOS, type
     sh tools/pico-os.sh ). Hercules opens, and starts PICO/OS by itself.
     If Windows warns you about a file from the internet, choose More info,
     then Run anyway. This new Hercules window is the console of the
     machine. Leave it open. A few seconds later a second window opens: the
     terminal, with the PICO/OS logo.
  2. Go to the terminal window. (On Linux and macOS, connect your terminal
     program to localhost, port 3270.)
  3. Log on as the guest. Type  guest  and press Enter. Then type the
     password, which is also  guest , in small letters, and press Enter.
     For security, the password does not show.
  4. PICO/OS uses PF keys. PF1 to PF12 are simply the keys F1 to F12 on
     your PC keyboard.
  5. Look around - Try these commands:
        explain topics        what you can ask about
        list                  the files
        rexx hello            run a program
        submit diary explain  run a job, and have each step explained
        edit notes            write something. PF3 saves it.

Add yourself, to have files of your own
  1. In the console window, type a forward slash, the word adduser, and
     your new user name:   /adduser myname
     A user name has at most 8 letters or digits.
  2. At the terminal, type  logoff .
  3. Type your new name and press Enter. Choose a password, and type it
     twice.
  Everybody knows the password of the guest, so keep nothing there that
  matters to you. Remove the guest if other people can reach your PICO/OS:
  type  /deluser guest  in the console window.

The next time, you need only to double-click pico-os.bat, and enter your name
and password. For one more terminal, double-click  terminal.bat .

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
     (For Linux and macOS, type sh tools/upgrade.sh and the name of the old
     folder).
  3. Wait about a minute to let all the automation complete. No need to do
     anything until you read THE UPGRADE IS DONE. PICO/OS
     is running then, and you can log on with your old password.
  Your old folder does not change, so you can always go back to it. From
  now on, start  pico-os.bat  in this folder.

UPDATE: with the small file PICO-OS-update.zip
  From the second release on, there is also a small zip for people who have
  PICO/OS already. It does not bring Hercules and wc3270 again.
  1. In the console window, type  /halt  and then  quit .
  2. Unpack PICO-OS-update.zip into your PICO/OS folder, and let it replace
     the files there. All your own files are inside  system.disk . That one
     is not in the zip, so it is not replaced.
  3. Double-click  upgrade.bat , and press Enter when it asks for a folder.
     (On Linux and macOS, type  sh tools/upgrade.sh )
     Wait until you read THE UPGRADE IS DONE.

If something is wrong
  pico-os.bat cannot find Hercules  Drag hercules.exe into its open Windows
                                    terminal. It remembers the place.
  The terminal says that the        PICO/OS is not running yet. Start
  machine refused the connection    pico-os.bat first, then terminal.bat.
  The letters in the terminal are   Double-click terminal-size.bat in the
  too large or too small            folder tools, and open a new terminal.
                                    The name of the PICO/OS folder must not
                                    have a space in it, or the size stays.
  The terminal does not connect     Is the console window open? Look there
                                    for a message about port 3270: another
                                    Hercules may be using it.
  You type, but nothing appears     Press the Tab key. It takes you to the
                                    place where you can type, after the >
  Hercules says that it could not   That is fine. It looks for a REXX for
  enable REXX                       its own scripts. PICO/OS has its own.
  A message is not clear            Type  explain , and nothing else.

README.txt, in the folder docs, describes everything else.
