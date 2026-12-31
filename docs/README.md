# Website and background reading

`index.html`, `style.css`, `tips.js` (the quick explainers) and the drawings in `images` are the PICO/OS website. It is one plain page, with nothing to build: change the text in `index.html` and that is all. To look at it on your PC, double-click `index.html`.

`rexx.html` is the PICO/OS REXX Guide. Do not change it by hand: change `manual/rexx/guide.md`, and run `manual/rexx/build.py`. In the same way, `pjl.html` is made in `manual/pjl`, `editor.html` in `manual/editor`, `hercules.html` in `manual/hercules`, and `hardware.html` in `manual/hardware`.

`menu.js` is the menu at the top of every page. To add a manual to the menu, add one line to the list in `menu.js`. A new page needs `<script src="menu.js"></script>` right after `<body>`.

## Inside the disk

This map shows how PICO/OS lays out its disk. It was drawn for **milestone 7**. The idea is still the same, but the numbers have changed as the system grew:

| | Milestone 7 | Milestone 14 |
|---|---|---|
| The system | Blocks 0 to 16 | Blocks 0 to 55 and 72 to 103 |
| The file list | Blocks 64 to 71, 32 bytes for each file | Blocks 56 to 71, 64 bytes for each file |
| Your files | From block 72 | From block 104 |

![Map of the PICO/OS disk at milestone 7](images/system-disk-map.png)
