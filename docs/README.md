# Website and background reading

`index.html`, `style.css`, `tips.js` (the quick explainers) and the drawings in `images` are the PICO/OS website. It is one plain page, with nothing to build: change the text in `index.html` and that is all. To look at it on your PC, double-click `index.html`.

`rexx.html` is the PICO/OS REXX Guide. Do not change it by hand: change `manual/rexx/guide.md`, and run `manual/rexx/build.py`. In the same way, `pjl.html` is made in `manual/pjl`, `editor.html` in `manual/editor`, `hercules.html` in `manual/hercules`, `hardware.html` in `manual/hardware`, and `made.html` in `manual/how-it-was-made`.

`menu.js` is the menu at the top of every page. To add a manual to the menu, add one line to the list in `menu.js`. A new page needs `<script src="menu.js"></script>` right after `<body>`.

## Inside the disk

This map shows how PICO/OS lays out its disk. It was drawn for **milestone 7**. The idea is still the same, but the numbers have changed as the system grew. For the disk as it is today, block by block, see chapter 7 of [How PICO/OS Was Made](https://ernietech101.github.io/PICO-OS/made.html).

![Map of the PICO/OS disk at milestone 7](images/system-disk-map.png)
