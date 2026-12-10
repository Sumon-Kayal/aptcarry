# Usage

[Back to README](../README.md)

AptCarry provides both a GTK interface and a command-line interface in the same Debian package.

### Graphical Interface

Launch AptCarry from your application menu or execute:

```bash
aptcarry-gtk
```

To inspect the current session output, select **Logs** in the sidebar. The page is accessible without choosing a backup directory and displays the terminal scrollback, including backup and restore output. Use **Refresh** to reload the output, **Copy Logs** to copy it, or **Save Logs** to export it for troubleshooting. The viewer itself is session-only. Privileged CLI operations additionally create private timestamped files in `/var/log/aptcarry/` (2 MiB maximum per file, with space reserved for the final status); these contain application messages and normal exit status, not all subprocess output. Review logs for private information before sharing.

The **Buy Tony George a coffee** link supports the original Aptik developer; AptCarry is independently maintained.

### Command-Line Interface

Display available commands and options:

```bash
aptcarry --help
```

Display the installed version:

```bash
aptcarry --version
```

Administrative privileges may be required for backup and restoration operations.

For additional information, see the [User Manual](../MANUAL.md).
