# Import the AptCarry source snapshot

The existing repository originally contained only README.md and LICENSE. This branch prepares the source import without changing main.

Download `AptCarry-1.0.0-dev2-noble-resolute-trixie.tar.gz` from the development conversation. From a directory containing the archive, run:

```bash
git clone --branch aptcarry-modernization https://github.com/Sumon-Kayal/reaptik.git
cd reaptik
tar -xzf ../AptCarry-1.0.0-dev2-noble-resolute-trixie.tar.gz --strip-components=1
rm IMPORT-SOURCE.md
git add --all
git diff --cached --stat
git commit -m "Import AptCarry 1.0.0-dev2 source and native build targets"
git push origin aptcarry-modernization
```

The archive replaces the staged README, changelog and workflows with the complete source snapshot, and adds the original component license files. The repository-level LICENSE remains unchanged. Review the diff and verify native build checks before merging. Never push this import directly to main.
