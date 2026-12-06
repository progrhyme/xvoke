# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

Each entry starts with a label that tells what it changes:

- `(skill)`: the behavior and the format of the skills
- `(plugin)`: the plugin package
- `(go)`: the `xvoke` command, written in Go, and the JSON Schema it embeds
- `(doc)`: the documentation
- `(repo)`: the repository itself

## [Unreleased]

## [0.0.5] - 2026-12-07

### Added

- (skill) The optional `tags` key of `project.yaml`, which lists the labels that classify the project.
- (go) The JSON Schema of `project.yaml` accepts `tags`.
- (go) The `xvoke index generate` command, which makes `index.yaml` and `index.md` in `xvokedir/` from the `project.yaml` of each project.
- (doc) The specification of `xvoke index generate`.

## [0.0.4] - 2026-12-06

### Added

- (skill) The `xv-init` skill, which installs the `xvoke` command of the plugin's version and creates `xvokedir/`.
- (repo) The workflow that tests the installation script on Linux, macOS, and Windows.
- (doc) The setup with `xv-init`.

## [0.0.3] - 2026-11-28

### Added

- (skill) The optional `schema_version` key of `project.yaml`.
- (go) The Go module of the `xvoke` command, and the JSON Schema of `project.yaml` that it embeds.
- (go) The `xvoke` command with `validate`, `schema`, `version`, and `help`. It writes JSON to the standard output.
- (repo) The Makefile, and the workflows of CI and of the release that attaches the binaries of `xvoke` to a GitHub Release.
- (doc) The specification of the `xvoke` command, its installation and usage, and the ADR that adds the command.
- (doc) The documentation conventions.

## [0.0.2] - 2026-11-23

### Added

- (skill) The `workflow_style.prefer_pull_request` setting of `project.yaml`. When it is `false`, `xv-run` works on the default branch directly and opens no pull request.

## [0.0.1] - 2026-11-23

### Added

- (skill) The `xv-run` skill, which carries out an instruction on a project through to a merged pull request.
- (skill) The `project.yaml` configuration file of a project, with its quality gates.
- (plugin) The Claude Code plugin manifest.
- (doc) The overview, the usage, and the installation guide.
- (repo) The MIT license.

[Unreleased]: https://github.com/progrhyme/xvoke/compare/v0.0.5...HEAD
[0.0.5]: https://github.com/progrhyme/xvoke/compare/v0.0.4...v0.0.5
[0.0.4]: https://github.com/progrhyme/xvoke/compare/v0.0.3...v0.0.4
[0.0.3]: https://github.com/progrhyme/xvoke/compare/v0.0.2...v0.0.3
[0.0.2]: https://github.com/progrhyme/xvoke/compare/v0.0.1...v0.0.2
[0.0.1]: https://github.com/progrhyme/xvoke/releases/tag/v0.0.1
