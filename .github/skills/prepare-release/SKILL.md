---
name: prepare-release
description: Prepare an AFI-Mod release by reviewing changes, suggesting a version, updating release notes, and running a HEMTT publish dry run without publishing. Use when asked to prepare a new release or Steam Workshop update.
---

# Prepare an AFI-Mod release

1. Inspect the working tree, `addons/main/script_version.hpp`, `CHANGELOG.md`,
   `.hemtt/project.toml`, and the relevant Git history. Preserve unrelated and
   uncommitted changes, including any release preparation already in progress.
2. Identify the last published release and review the changes since its
   baseline, including relevant uncommitted changes. Do not assume the latest
   Git tag is the latest published release. If the baseline cannot be
   established reliably, ask the user before writing release notes.
3. Suggest a new version based on the changes and existing versioning practice.
   Ask the user to confirm the version before editing; honor a version the user
   has already explicitly supplied. If that version is already being prepared,
   update the existing entry rather than duplicating it.
4. Update `MAJOR`, `MINOR`, and `PATCH` in
   `addons/main/script_version.hpp` as needed. Add or update the matching
   `## [version]` entry in `CHANGELOG.md`, summarizing verified user-visible
   changes under appropriate Keep a Changelog headings. Preserve older entries
   and avoid claiming changes that cannot be verified.
5. Tell the user that the dry run builds release artifacts and can overwrite
   the latest release archive. Run `hemtt publish --dry-run` from the repository
   root. Check that the resolved version, Workshop target, change note, and
   build output match the intended release. Surface errors and resolve them
   where safe; never report success if validation fails.
6. Report the prepared version, release notes, dry-run outcome, and artifact
   locations. Identify any remaining manual steps or blockers.

Never run a real publish, create a Git tag, or commit changes as part of this
workflow. Do not use publishing flags that omit `--dry-run`.
