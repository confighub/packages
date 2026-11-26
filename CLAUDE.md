# confighub/packages

Installer packages for software that has no ConfigHub repository of its own,
published as `ghcr.io/confighub/packages/<name>`. **Public repository**: no
customer names, internal hostnames or account ids.

Read `docs/design.md` before changing how a package is laid out or published.

- One package per directory under `packages/`. The directory name is the
  package name.
- Never edit files under an `upstream/` directory. They are written by the
  package's `update.sh`; a change the package needs goes into that script.
- Never set a version by hand. `tools/update <package> [<version>]` sets it in
  `upstream.yaml` and `installer.yaml` together.
- `tools/test` must pass before a commit. It needs the installer on PATH
  (`tools/install-installer <dir>`), and no ConfigHub server or cluster.
- A published version is never overwritten. `tools/publish` skips it.
- Merging to main publishes: the publish workflow pushes every package whose
  version the registry does not have.
- For installer behavior, read the installer's `docs/author-guide.md` from
  `origin/main` of `confighub/installer`, and run the installer release
  pinned in `tools/versions.env`.
