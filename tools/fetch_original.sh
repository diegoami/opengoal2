#!/usr/bin/env bash
# Copy GOAL.EXE and GOAL.DAT from the owner's private Drive folder into .cache/original (git-ignored).
# Only `rclone copyto` from Drive, with a read-only scope; nothing is written there.
# Uses a configured `goal2drive:` remote, or the GOAL2_RCLONE_TOKEN / _CLIENT_ID / _CLIENT_SECRET variables of
# a cloud session, which stay in this process's environment and are not written to a configuration file.
set -euo pipefail
cd "$(dirname "$0")/.."
command -v rclone >/dev/null || { echo "rclone is not installed (https://rclone.org/downloads)"; exit 1; }
if [ -n "${GOAL2_RCLONE_TOKEN:-}" ]; then
  export RCLONE_CONFIG=/dev/null RCLONE_CONFIG_GOAL2DRIVE_TYPE=drive RCLONE_CONFIG_GOAL2DRIVE_SCOPE=drive.readonly
  export RCLONE_CONFIG_GOAL2DRIVE_ROOT_FOLDER_ID=1Hinad39nvcEG7ehxO38Rv8-BSUSzrTLd  # goal2's artifacts.json
  export RCLONE_CONFIG_GOAL2DRIVE_TOKEN="$GOAL2_RCLONE_TOKEN"
  export RCLONE_CONFIG_GOAL2DRIVE_CLIENT_ID="${GOAL2_RCLONE_CLIENT_ID:-}"
  export RCLONE_CONFIG_GOAL2DRIVE_CLIENT_SECRET="${GOAL2_RCLONE_CLIENT_SECRET:-}"
fi
mkdir -p .cache/original
for name in GOAL.EXE GOAL.DAT; do
  rclone copyto "goal2drive:$name" ".cache/original/$name" 2>/dev/null || { echo "could not copy $name"; exit 1; }
done
sha256sum -c <<'SUMS'
a6928b0bb7cda0303ac8daf8690efc56ef1792dddaccb5c6f3d85af1f68d3664  .cache/original/GOAL.EXE
bc5e5c04434d31f350eb7803afc3810333393e049d50dde559797a5b068c60ca  .cache/original/GOAL.DAT
SUMS
# Turbo Pascal 5.5, optional: TP55/TPC.EXE and TP55/TURBO.TPL in the same folder. The hashes are those of the
# copy that identified the compiler (goal2-archaeology E035, outputs/20261017a/run.log, at 272639d4).
mkdir -p .cache/tp55
for name in TPC.EXE TURBO.TPL; do
  if ! rclone copyto "goal2drive:TP55/$name" ".cache/tp55/$name" 2>/dev/null || [ ! -f ".cache/tp55/$name" ]; then
    echo "Turbo Pascal 5.5 is not in the Drive folder (TP55/$name); use make compiler ARCHIVE=... instead"; exit 0
  fi
done
sha256sum -c <<'SUMS'
3155758683fc993653ad7076a0fa2b7d269d8838f4725f424b791f43dc56a909  .cache/tp55/TPC.EXE
98d24b53817139cb83b7f4ed2723de103772af93a43c9e1e9d8d6d01298b6949  .cache/tp55/TURBO.TPL
SUMS
