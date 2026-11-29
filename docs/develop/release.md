# Release procedure

This document describes how to release a version of xvoke. A person can follow it with no skill and no script.

In the steps below, `X.Y.Z` is the version to release, and `PREV` is the previous tag, such as `v0.0.2`. Releasing is done by a maintainer, or by an agent that a maintainer directs.

## Steps

1. **Branch.** From the latest `main`, create the branch `release/vX.Y.Z`.
2. **Version.** Set `version` in `plugin/.claude-plugin/plugin.json` to `X.Y.Z`.
3. **Changelog.** In `CHANGELOG.md`:
   - Move the content of `[Unreleased]` to a new section, `## [X.Y.Z] - YYYY-MM-DD`, and leave `[Unreleased]` empty.
   - Fix the comparison links. `[Unreleased]` compares `vX.Y.Z...HEAD`, and `[X.Y.Z]` compares `PREV...vX.Y.Z`.
4. **Check.**
   - `.github/scripts/release-notes.sh X.Y.Z` prints the release notes.
   - The installation example in `README.md` and the version examples in `docs/spec/cli.md` match `X.Y.Z`. If they do not, fix them in the release commit.
5. **Commit.** Use the subject `🚀 release: vX.Y.Z`. The `release` prefix is defined in [AGENTS.md](../../AGENTS.md).
6. **Pull request.** Open a pull request whose title is the same as the commit subject. The description has three sections:
   - `What`: the changes of the release commit.
   - `Pull requests in this release`: the pull requests merged since `PREV`, one line each, with the number and the title. Find them with `git log PREV..main --merges` and `gh pr list --state merged`.
   - `Next`: after the merge, tag the merge commit as `vX.Y.Z`. The release workflow builds the binaries, and creates the GitHub Release.

   `scripts/release-pr-body.sh X.Y.Z` prints this description. You can also write the description by hand.
7. **Merge.** A maintainer merges the pull request. Confirm that its state is `MERGED`, for example with `gh pr view --json state`.
8. **Tag.** Create the annotated tag `vX.Y.Z`, with the message `vX.Y.Z`, on the merge commit, and push the tag. Publishing is hard to undo, so a maintainer confirms before this step.
9. **Verify.**
   - The run of `release.yml` succeeded.
   - The Release has an archive for each target that `release.yml` builds, and the checksums file.
   - Download a binary, check it against the checksums, and confirm that `xvoke version` returns `X.Y.Z`.
10. **Clean up.** Update the local `main`, and delete the branch `release/vX.Y.Z`.

If the workflow fails after the tag is pushed, a maintainer investigates, and decides how to recover. This document does not describe a retry.
