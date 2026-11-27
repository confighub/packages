# confighub/packages

Installer packages for software that has no ConfigHub repository of its own,
published as `ghcr.io/confighub/packages/<name>`. **Public repository**: no
customer names, internal hostnames or account ids.

Read `docs/design.md` before changing how a package is laid out or published.

- One package per directory under `packages/`. The directory name is the
  package name.
- Never edit files under an `upstream/` directory. They are written by the
  package's `update.sh`; a change the package needs goes into that script.
- A package's version is its own, and is not the upstream version. Never set
  either by hand: `tools/update <package> [<version>]` moves the package to an
  upstream version and raises the package version; `tools/bump <package>`
  raises it for a change of our own.
- Every change to a package other than its README needs a new package
  version, or it is never published. `tools/check-bump <base commit>` checks
  this, and CI runs it.
- `tools/test` must pass before a commit. It needs the installer on PATH
  (`tools/install-installer <dir>`), and no ConfigHub server or cluster.
- A published version is never overwritten. `tools/publish` skips it.
- Merging to main publishes: the publish workflow pushes every package whose
  version the registry does not have.
- For installer behavior, read the installer's `docs/author-guide.md` from
  `origin/main` of `confighub/installer`, and run the installer release
  pinned in `tools/versions.env`.
