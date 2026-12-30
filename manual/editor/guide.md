Use the editor to write or change a text, a job or a REXX program. In this chapter you write a camping list and then change it in every way the editor knows. Follow along at your own terminal: every screen shown here came from PICO/OS, and yours should look the same.

You need a 3270 terminal, and you must be logged on. The keys PF1 to PF12 are F1 to F12 on your PC, so this chapter calls them F1 to F12.

## 3.1 Your first text

1. Type `edit camping` and press Enter. There is no file called CAMPING yet, so the editor begins a new one.
2. Type `Tent` and press Enter. The next line opens by itself.
3. Type `Sleeping bags` and press Enter. Then type `Lantern` and press Enter.

[[three|bc|Three lines typed, and the dots of a fourth one waiting]]

4. Press Enter once more, on the empty line. That tells the editor you are done typing, and the empty line goes away.
5. Press F3. The editor saves your text and ends.

To see that it is really there, type `show camping`:

[[saved|s|The editor has saved the file, and SHOW displays it]]

PICO/OS called the file DAVE.CAMPING.TEXT: the owner, the name and the type. To open it again, type `edit camping`.

**Note:** To write a job or a REXX program, add the type to the name: `edit backup.job` or `edit hello.rexx`.

## 3.2 The parts of the screen

[[DRAWING]]

| Part | What it is for |
| --- | --- |
| **A** Title line | The file you are editing, the first line you can see, and how many lines there are |
| **B** Message line | A rule, until the editor has something to tell you |
| **C** Your text | Type over it to change it |
| **D** Line numbers | Type a **line command** over a number, such as `d` to delete that line |
| **E** Command line | After the `>`, type a command for the whole text, such as `find lantern` |
| **F** Key line | The keys you will use most |

So there are three places to type: the numbers, the text and the `>` line. Whatever you type, wherever you type it, **nothing happens until you press Enter or an F key**. You can change ten lines, type two line commands, and send it all with one Enter.

The lines "Top of text" and "End of text" are only markers. They are not in your file.

To get from place to place, use the arrow keys, or these:

| Key | Where the cursor goes |
| --- | --- |
| Tab | To the next place where you can type: a number, then its text, then the next number |
| F12 | From the text to the `>` line. Press it again to go back to where you were. |

## 3.3 Change words on a line

**Type over them.** Move the cursor to the S of "Sleeping bags" and type `Blankets`. The new word covers the old one, letter by letter, and what you did not cover stays:

[[over|b|Blankets has covered Sleeping, but not the rest of the line]]

Press the Delete key until "bags" is gone, and then press Enter.

**Make room for more.** Move the cursor to the T of "Tent". Press the Insert key, and type `Large` and a space. The rest of the line moves to the right. Press Insert again to go back to typing over. Then press Enter.

[[insmode|b|After both changes]]

## 3.4 Work with whole lines

A line command is one letter, typed over a line number. The letters are easy to remember: **I**nsert, **D**elete, **R**epeat, **C**opy, **M**ove.

### Insert lines

1. Type `i` over the number of line 2.

[[i1|b|An I over line 2, before you press Enter]]

2. Press Enter. An empty line opens below line 2.

[[i2|b|The dots mark the new line]]

3. Type `Camp stove` and press Enter. Type `Matches` and press Enter. Then press Enter on the empty line to stop.

[[i3|b|Two new lines, and the others have moved down]]

To put something above line 1, type `i` over the stars of "Top of text". Try it: add the title `CAMPING LIST`. For an empty line below the title, press the space bar once and then Enter. (An inserted line where you type nothing at all goes away again.) Press Enter once more to stop.

[[top|b|A title and an empty line at the top]]

### Delete a line

Type `d` over the number of the line, and press Enter. It is summer, so the blankets can stay at home.

[[d1|b|Before you press Enter]]

[[d2|b|After]]

### Repeat a line

`r` makes a second copy, right below the first. That saves typing when two lines are nearly the same. Type `r` over the number of "Camp stove" and press Enter. Then type `Stove fuel` over the second one, and press Enter.

[[r2|b|The repeated line, with new words typed over it]]

### Move or copy a line

To move or copy, the editor needs to know two things: which line, and where to.

- Type `m` over the line to move, or `c` over the line to copy.
- Type `a` over another line to put it **after** that line, or `b` to put it **before**.

Here the lantern moves to a place after the tent:

[[m1|b|M on the line to move, and A on the line it should follow]]

[[m2|b|After you press Enter]]

Copying works the same way, but the line also stays where it was. Type `c` over the empty line 2, and `a` over line 4. Press Enter, and the list has two groups with a space between them.

[[c2|b|The empty line, copied after the lantern]]

The two places may be far apart. Mark one of them, press F8 or F7 to find the other, and mark that. The editor remembers the first one.

### Many lines at once

**With a number.** `d3` deletes three lines, beginning with this one. `i5` opens five empty lines, and `r10` repeats a line ten times. `c4` and `m4` take four lines.

**With a pair.** If you would rather not count, mark the first and the last line with a double letter: `dd`, `rr`, `cc` or `mm`. This makes the lines a **block**. Here the kitchen things, with the empty line above them, move to the top of the list:

[[mm1|b|MM on the first and the last line of the block, and A where it should go]]

[[mm2|b|The whole block has moved]]

If you change your mind about a line command, type `reset` on the `>` line and press Enter. The editor forgets the commands that are still waiting. It does not bring back lines that you have deleted.

## 3.5 Move around in a long text

A short list fits on one screen, so make something longer to practice on. Press F3 to save your list. Then type `edit practice`, and type one line: `This is a practice line.` Press Enter twice. Now type `r60` over its number and press Enter. You have 61 lines.

| To go | Do this |
| --- | --- |
| Down or up one screen | Press F8 or F7. One line of the old screen stays in view, so that you do not lose your place. |
| To the first or the last line | Type `top` or `bottom` on the `>` line, and press Enter |
| To line 30 | Type `30` on the `>` line, and press Enter |
| To the right, for a long line | Press F11. F10 goes back. |

A line can hold 80 characters, but only 72 of them fit beside the line numbers. F11 shows columns 9 to 80, and the title line then says "Col 9".

When you have tried it all, type `cancel` on the `>` line. The practice file is not saved.

## 3.6 Find and change words

### Find

Open your list again with `edit camping`. Type `find stove` on the `>` line, and press Enter. The cursor jumps to the first "stove" that it finds, starting from the first line on your screen. Press F5 for the next one, and F5 again for the one after that. After the last one, the search goes on from the top, and the editor says so:

[[f3|bm|There were only two, so the third search comes back to the first]]

Capitals make no difference: `find stove` finds "Stove", too. You can also type just `f stove`.

### Change one at a time

1. Type `change stove burner` on the `>` line, and press Enter. The first "stove" is now "burner".
2. Press F5 to look at the next one. Nothing changes yet.
3. Press F6 to change it, or F5 to skip it and look at the one after.

The new word is typed in exactly as you wrote it, so check the capitals: "Stove fuel" becomes "burner fuel".

### Change them all

Add the word `all`, and every one in the text changes at once. Put quotes around words with a space in them:

`change burner 'gas burner' all`

[[ALL|bm|The message line says how many were changed]]

To take a word out, change it to nothing: two quotes with nothing between them. Take out the space after the word as well, by putting it inside the first quotes: `change 'large ' ''`

**Note:** The editor looks for letters, not for whole words. `change tent cabin all` would also turn "content" into "concabin". Before you use `all`, press F5 a few times to see what it will find.

## 3.7 Save and leave

| To | Do this |
| --- | --- |
| Save and leave | Press F3, or type `end` on the `>` line |
| Save and go on editing | Type `save` on the `>` line |
| Leave without saving | Type `cancel` on the `>` line |

### If you made a mess

There is no undo, but there are two ways back.

**You want the file as it was.** Type `cancel` on the `>` line. Then open the file again by its name: `edit camping`. You get the text as you last saved it. That is a good reason to type `save` before you try something big.

**You did not mean to cancel.** Type `edit`, with no name:

[[CANCEL|s2|CANCEL tells you how to get back]]

Your text comes back, with all the changes you made.

This works until you edit another file, or until PICO/OS is stopped.

### If the terminal closes

If the terminal window closes while you are editing, the text stays in the memory of PICO/OS. Connect again, log on, and type `edit` with no name. If you try to edit something else first, PICO/OS warns you:

[[lost|s1|PICO/OS still has a text that was not saved]]

## 3.8 When something goes wrong

If the editor does not understand something, it says why on line 2 of the screen, and waits for you to put it right.

| The message says | What to do |
| --- | --- |
| `PED009E` NOT AN EDIT COMMAND | The word on the `>` line is not one the editor knows. Commands such as LIST and PRINT work only after you leave it. |
| `PED010E` NOT A LINE COMMAND | There is a wrong letter on a line number. Type the right one over it, or type `reset`. |
| `PED011I` NOW MARK THE OTHER END OF THE BLOCK | You typed `dd`, `rr`, `cc` or `mm` once. Type it on the last line, too. |
| `PED012I` MARK LINES (C OR M) AND A PLACE (A OR B) | The editor knows which line but not where to, or the other way around. Mark the missing one. |
| `PED013E` THAT DOES NOT WORK ON THIS LINE | "Top of text" takes only `i` and `a`, and "End of text" only `b`. |
| `PED014E` ONE COPY OR MOVE AT A TIME, PLEASE | Too many lines or places are marked. Type `reset` and begin again. |
| `PED015E` LINES CANNOT MOVE INTO THEMSELVES | The place you marked is inside the block. Type `reset` and choose another place. |
| `PED017W` NOT FOUND | The text does not have that word. |
| `PED018W` THE LINE WOULD BECOME TOO LONG | A line holds 80 characters. Split the line in two first. |
| `PUS016E` ONLY THE CONSOLE CAN CHANGE PICO1 FILES | You can look at these files but not save them. Leave with `cancel`, and make a copy of your own: `copy pico1.primes.rexx primes.rexx` |
| `PDS016W` NO TEXT, SO NOTHING WAS SAVED | You deleted every line. Leave with `cancel`. To remove the file itself, type `delete` and its name. |

If F3 does not let you leave, look at line 2 of the screen. A line command is probably still waiting. Finish it, or type `reset` and press F3 again.

To learn more about any message, leave the editor and ask: `explain ped012`.

## 3.9 Nobody told me that

**Why does nothing happen while I type?** A 3270 terminal keeps what you type to itself. PICO/OS sees it only when you press Enter or an F key, and then it gets the whole screen at once. In the days of these terminals, one mainframe served hundreds of people, and this kept them from interrupting it with every letter.

**Why did my empty line disappear?** The editor takes an empty new line to mean "I am done typing". If you want an empty line in your text, press the space bar once in it, and then Enter.

**Does it matter where on the line number I type?** No. `d` works on any of the six places. It is easiest to press Tab, which takes you to the first.

**Can I use capitals?** Yes. `D` and `d` are the same, and so are `FIND` and `find`. In your text, capitals stay as you typed them.

**Will the numbers be in my file?** No. The editor counts the lines again each time it draws the screen, so they are always 1, 2, 3.

**Why does the other terminal wait?** PICO/OS does one thing at a time. While you are editing, the other terminals and the console have to wait. Press F3 when you go for coffee.

**Is this how it works on a big mainframe?** Very nearly. The editor of ISPF, which many mainframe people use every day, has the same line commands I, D, R, C and M, the same A and B, and the same double letters for a block. F3, F7 and F8 do the same there, too. What you learn here, you can use there.

## 3.10 Quick reference

### Keys

| Key | What it does |
| --- | --- |
| Enter | Takes in what you typed |
| F1 | Shows the help. Enter goes back to your text. |
| F3 | Saves and leaves |
| F5 | Finds the next one |
| F6 | Changes the next one |
| F7, F8 | Up, down |
| F10, F11 | Shows columns 1 to 72, or 9 to 80 |
| F12 | Jumps between the text and the `>` line |

### Line commands

| Type over a number | What it does |
| --- | --- |
| `i` `i5` | Inserts one line, or five, below this one |
| `d` `d3` `dd` | Deletes a line, three lines, or a block |
| `r` `r10` `rr` | Repeats a line once, ten times, or repeats a block |
| `c` `c4` `cc` | Copies a line, four lines, or a block |
| `m` `m4` `mm` | Moves a line, four lines, or a block |
| `a` `b` | The place for a copy or a move: after this line, or before it |

### On the > line

| Command | What it does |
| --- | --- |
| `find word` | Finds a word. `f` is short for it. |
| `change old new` | Changes the first one it finds. `c` is short for it. |
| `change old new all` | Changes every one |
| `top` `bottom` `30` | Goes to the first line, the last line, or line 30 |
| `save` | Saves, and stays in the editor |
| `end` | Saves and leaves |
| `cancel` | Leaves without saving |
| `reset` | Forgets line commands that are still waiting |
| `help` | The same as F1 |

### Limits

| What | At most |
| --- | --- |
| A line | 80 characters |
| A text | 10,000 lines |
| A file | 32,768 bytes. Each line takes its length plus one. |
| Words to find or change | 40 characters |
