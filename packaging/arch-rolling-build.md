# Compile AptCarry on current Arch Linux (experimental)

This archive contains the exact AptCarry release source, not Arch Linux OS
source. Install the build and runtime prerequisites listed in
docs/NON-DEBIAN.md using Pacman. Then, from the extracted source directory,
as a normal user:

```sh
make
python3 -m unittest discover -s tests -v
```

After successful tests, use the staged installation procedure in
docs/NON-DEBIAN.md, then `sudo make install` on a disposable host.
Keep the exact source for removal. Full migration is not validated.
Alternatively use the universal installer for automatic package-manager installation.
