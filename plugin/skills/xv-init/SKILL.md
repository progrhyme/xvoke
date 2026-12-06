---
name: xv-init
description: Sets up xvoke by installing the xvoke command of the plugin's version and creating the xvokedir/ directory in the workspace. Takes no arguments. Runs only when invoked through the skill command (/xv-init); it has no natural-language trigger conditions.
---

# xv-init

The workspace is the directory the session started in.

## Prerequisites

- Bash. On Windows, use a Bash such as the Git Bash of Git for Windows. If there is no Bash, tell the user and stop.
- `curl` or `wget`, `sha256sum` or `shasum`, `tar`, and network access to GitHub.
- This skill inside the xvoke plugin: the script reads the version from the plugin manifest.

## Workflow

### 1. Install the command

Run `scripts/install-cli.sh` of this skill with `bash`, by its full path, from the workspace:

```bash
bash {directory of this skill}/scripts/install-cli.sh
```

If the user names a directory to install into, add `--dir {directory}`.

Act on the exit status:

- `0`: the command of the plugin's version is installed. Go on.
- `3`: the installed version differs, and nothing is changed. Show both versions and the path from the output, and ask the user whether to replace the command. If the output says that the path is a symbolic link, also show the file it points to, which is what gets replaced. If the user agrees, run the script again with `--update` added. Otherwise go on without updating.
- Any other status: show the error and stop. Do not install the command by other means, and do not use `sudo`, because the user decides how to change their system.

If the output says that the directory is not on `PATH`, tell the user. Do not edit `PATH` or shell startup files.

### 2. Create xvokedir/

Create the directory `xvokedir/` in the workspace, if it does not exist. Create nothing in it: registering a project is not part of this skill.

### 3. Report

Report the version and the path of the command, whether `xvokedir/` was created or existed, and anything the user still has to do.
