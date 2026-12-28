# Tests

`smoke.py` is the one to start with. It copies the `run` folder, starts PICO/OS in Hercules, logs on at a 3270, and checks the answers to a few commands. It needs Linux, Python 3, Hercules 3.x and s3270:

```
sudo apt install hercules s3270
python3 tests/smoke.py
```

To check an unpacked release instead, put its folder after the command.

The other files are the working scripts used while milestone 21 was built. They are kept for reference and do not run as they are: they expect older disks and a folder layout that are not in this repository.
