# Compile AptCarry on Fedora 45 (experimental)
 
This archive contains the exact AptCarry release source, not Fedora OS source.
Install the build and runtime prerequisites listed in docs/NON-DEBIAN.md using
DNF. Then, from the extracted source directory, as a normal user:

```sh
make
python3 -m unittest discover -s tests -v
```

After successful tests, use the staged installation procedure in
docs/NON-DEBIAN.md, then `sudo make install` on a disposable host.
Do not install a foreign package manager. Repository/cache migration is
unavailable on Fedora. Full migration is not validated. Alternatively use the
universal installer for automatic package-manager installation.
