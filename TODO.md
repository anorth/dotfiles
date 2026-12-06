# TODO

Things discussed but not yet done. The scope rule in `README.md` applies: if it
needs a `uname` check, it doesn't belong here.

## Mechanisms

- **A manifest file.** `install.sh` currently declares links in a `LINKS` array
  inline. If it grows much further, move it out to a file. Submodules stay
  rejected: pinning fights against a repo you're actively editing.
