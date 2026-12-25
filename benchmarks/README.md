# Benchmarks

`run.py` does the same work with dal and git and prints a Markdown table. It needs Python 3 and Git.

```sh
make bench
python3 benchmarks/run.py --files 10000 --commits 300 --rounds 15
```

The Benchmark workflow runs it on a GitHub runner. Start it from the Actions tab and read the table in the summary of the run.

## What is measured

* The files are made up text of 10 to 120 lines in 400 folders. Each of the 300 commits adds a line to 5 files.
* Every time is the whole process from start to exit, as someone at a terminal would wait for it. Git and dal take turns, and the table shows the median.
* A commit is `git add -A` and `git commit` for Git, and `dal commit` for Dal.
* The clones go through the network code of both tools, without a network. Git runs with `--no-local`, because it would link the files of a local repository otherwise. Contents on demand is `--filter=blob:none` for Git and the default for Dal.
* Packing is measured once, since a second run would find nothing to do.

## How to read it

* Runners differ. Between runs the ratio of a small commit went from 0.74x to 0.97x, and a switch from 1.06x to 1.41x. Compare rows of one run only.
* Switching is measured before packing. After `dal gc` old versions sit in compressed blocks, and a switch that touches many files has to open most of them. There Git is about twice as fast.
* A repeated `dal gc` reads and writes everything again. Git notices that there is nothing to do.
