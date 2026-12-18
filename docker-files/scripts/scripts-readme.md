# Opal scripts


## opalPullAllRepos

Pulls all required repositories that you do not currently have checked out into the same directory as opal-shared-infrastructure. This includes:
- opal-shared-infrastructure
- opal-fines-service
- opal-user-service
- opal-logging-service
- opal-file-handler-service
- opal-maintenance-service

## opalBuild

Builds the Opal Docker stack, including `opal-maintenance-service`, from the directory `opal-shared-infrastructure` is stored in.

You need to specify what `git` operation to perform : `-localBranches`, which fetches/pulls 
the current branch in each repo; `-localMaster` (`-lm`) to check out `master` first; 
`-c`/`-current` to skip any git operations.

The script will then `./gradlew clean assemble` each repository (unless you specify 
`--skipClean` or `-sc`), before building the docker images and then starting the stack.

Without `-r`, the script asks whether to reset all five Opal service databases
(default: No). Use `-r` or `--reset-db` to reset them without a prompt. This
deletes the service database data and preserves Redis data.

Examples:

```
./scripts/opalBuild.sh -lb
./scripts/opalBuild.sh -lm
./scripts/opalBuild.sh -c -sc
./scripts/opalBuild.sh -c -r
```

## opalDown

Stops and removes the backend Docker stack by default. Add `-frontend` or `-fe`
to also stop and remove the frontend. Add `--reset` or `-r` to also delete volumes.
The frontend and reset options can be combined in either order.

Without the frontend option, frontend containers are left running and may keep
the shared Docker network in use.

Examples:

```
./scripts/opalDown.sh
./scripts/opalDown.sh -r
./scripts/opalDown.sh -fe
./scripts/opalDown.sh -r -fe
```

## opalFinesRebuild

Stops and removes only the `opal-fines-service` container, optionally removes
the local image, rebuilds, and starts the service again. Add `-r` (or
`--reset-db`) to delete and recreate only this service’s database in the shared
Postgres container before restarting. All data in that database is lost; the
service runs its normal database migrations on startup. Without `-r`, you are
prompted to reset the database; press Enter or answer `n` to preserve it.

Examples:

```
./scripts/opalFinesRebuild.sh
./scripts/opalFinesRebuild.sh --branch my-feature
./scripts/opalFinesRebuild.sh --keep-image
./scripts/opalFinesRebuild.sh --skip-gradle
./scripts/opalFinesRebuild.sh -r
```

## opalUserRebuild

Stops and removes only the `opal-user-service` container, optionally removes
the local image, rebuilds, and starts the service again. Add `-r` (or
`--reset-db`) to delete and recreate only this service’s database in the shared
Postgres container before restarting. All data in that database is lost; the
service runs its normal database migrations on startup. Without `-r`, you are
prompted to reset the database; press Enter or answer `n` to preserve it.

Examples:

```
./scripts/opalUserRebuild.sh
./scripts/opalUserRebuild.sh --branch my-feature
./scripts/opalUserRebuild.sh --keep-image
./scripts/opalUserRebuild.sh --skip-gradle
./scripts/opalUserRebuild.sh -r
```

## opalLoggingRebuild

Stops and removes only the `opal-logging-service` container, optionally removes
the local image, rebuilds, and starts the service again. Add `-r` (or
`--reset-db`) to delete and recreate only this service’s database in the shared
Postgres container before restarting. All data in that database is lost; the
service runs its normal database migrations on startup. Without `-r`, you are
prompted to reset the database; press Enter or answer `n` to preserve it.

Examples:

```
./scripts/opalLoggingRebuild.sh
./scripts/opalLoggingRebuild.sh --branch my-feature
./scripts/opalLoggingRebuild.sh --keep-image
./scripts/opalLoggingRebuild.sh --skip-gradle
./scripts/opalLoggingRebuild.sh -r
```

## opalFileHandlerServiceRebuild

Stops and removes only the `opal-file-handler-service` container, optionally removes
the local image, rebuilds, and starts the service again. Add `-r` (or
`--reset-db`) to delete and recreate only this service’s database in the shared
Postgres container before restarting. All data in that database is lost; the
service runs its normal database migrations on startup. Without `-r`, you are
prompted to reset the database; press Enter or answer `n` to preserve it.

Examples:

```
./scripts/opalFileHandlerRebuild.sh
./scripts/opalFileHandlerRebuild.sh --branch my-feature
./scripts/opalFileHandlerRebuild.sh --keep-image
./scripts/opalFileHandlerRebuild.sh --skip-gradle
./scripts/opalFileHandlerRebuild.sh -r
```

## opalMaintenanceRebuild

Stops and removes only the `opal-maintenance-service` container, optionally removes
the local image, rebuilds, and starts the service again. Add `-r` (or
`--reset-db`) to delete and recreate only this service’s database in the shared
Postgres container before restarting. All data in that database is lost; the
service runs its normal database migrations on startup. Without `-r`, you are
prompted to reset the database; press Enter or answer `n` to preserve it.

Examples:

```text
./scripts/opalMaintenanceRebuild.sh
./scripts/opalMaintenanceRebuild.sh --branch my-feature
./scripts/opalMaintenanceRebuild.sh --keep-image
./scripts/opalMaintenanceRebuild.sh --skip-gradle
./scripts/opalMaintenanceRebuild.sh -r
```


## Install as commands
If you would like to be able to run these commands from any terminal, you can do the following.

Identify your project structure / the path to your projects
```bash
pwd
```
For me this outputs `/Users/cadefaulkner/opal/opal-shared-infrastructure/docker-files-scripts`
the part of interest is `/Users/cadefaulkner/opal`
yours may be `/Users/youruser/documents/opal` this is what you will define as your `BASE_DIR`.
---
Define your `BASE_DIR` as a variable accessible in your environment.

For Bash
```
echo 'export BASE_DIR=/Users/youruser/opal' >> ~/.bashrc
```
For Zsh (default mac terminal)
```
echo 'export BASE_DIR=/Users/youruser/opal' >> ~/.zshrc
```
Then reload (you can also close and re-open the terminal)
```zsh
source ~/.zshrc   # or ~/.bashrc
```
---
Run this command, it will make the files in `~/bin` available to your terminal.
```
echo 'export PATH="$HOME/bin:$PATH"' >> ~/.zshrc
```

The following will ensure `~/bin` exists and install the scripts to that location.
```bash
mkdir -p "$HOME/bin"

install -m 755 ./opalBuild.sh "$HOME/bin/opalBuild"
install -m 755 ./opalDown.sh  "$HOME/bin/opalDown"
```
---
The scripts can now be used from any terminal.

Examples:
```
opalBuild
opalBuild -lb
opalBuild -lm
opalBuild -c

opalDown
opalDown -r
```
