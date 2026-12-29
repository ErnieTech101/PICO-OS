# Making a release

`build.py` makes the two zip files that go on the release page:

| File | For whom |
|---|---|
| `PICO-OS.zip` | Everyone. It holds the `run` folder, the source with its listings, and Hercules and wc3270 for Windows. |
| `PICO-OS-update.zip` | People who have PICO/OS already. It leaves out Hercules and wc3270. It comes with every release after the first. |

Neither one holds `system.disk`, the name of the user's own disk, so unpacking a newer PICO/OS over an older one never replaces anybody's files.

It takes the committed files only, so commit first. It also needs the 64-bit Windows zip of Hercules 4.9.1 from its [release page](https://github.com/SDL-Hercules-390/hyperion/releases), a folder with `wc3270.exe` and its `LICENSE.txt` from [x3270](https://sourceforge.net/projects/x3270/), and a folder with the listings that the assembler made:

```
python3 release/build.py Hercules-4.9.1.11612-SDL-gee86c4de-x64.zip wc3270 listings output
```

Put `hercules-4.9.1-source.zip`, the complete source of Hercules, on the release page too. Its license asks for that.

`session.py` makes the terminal settings in `run/system/letters`. `notes` holds the notes and licenses that go into the folders of Hercules and wc3270.

## The number of a release

- **1.0.1** repairs things, and brings nothing new.
- **1.1** brings something new.
