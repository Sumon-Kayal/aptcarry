# ReAptik

ReAptik is a Linux system migration utility distributed as a **single package**
containing both the command-line application and its GTK graphical frontend.

## Components

- `reaptik` — command-line system migration utility.
- `reaptik-gtk` — GTK3 graphical frontend for ReAptik.

The GTK frontend uses the `reaptik` command-line application for migration
operations, so both components are installed together by the `reaptik` package.

## Building

Build both applications:

```bash
make
```

Install them:

```bash
sudo make install
```

The package installs:

- `/usr/bin/reaptik`
- `/usr/bin/reaptik-gtk`
- the ReAptik polkit policy
- the `reaptik-gtk.desktop` launcher
- the GTK application icon and resources

## Debian package

The Debian package name is simply **reaptik**. It contains both the CLI and
GTK frontend; there is no separate `reaptik-gtk` package.

See [MANUAL.md](MANUAL.md) for usage details.
