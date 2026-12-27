#!/bin/bash
#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Applies the kylevess patches on top of a LineageOS 16.0 tree.
# Safe to run again: already applied patches are skipped.

set -e

PATCHES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOP="${ANDROID_BUILD_TOP:-$(cd "$PATCHES_DIR/../../../.." && pwd)}"
# Only used for plain-file projects (no .git): later patches can change
# context added by earlier ones, so reverse dry-run alone is not enough to
# recognize an already-applied patch.
PATCH_MARKER="$TOP/.kylevess-patches-applied"

PROJECTS="
bionic
system/core
frameworks/base
frameworks/native
frameworks/av
hardware/samsung
packages/apps/Settings
packages/apps/Jelly
packages/apps/Recorder
vendor/lineage
"

# Refuse to start if any git-backed project has uncommitted changes: git am -3
# would abort partway through and leave the tree in a confusing state.
for project in $PROJECTS; do
    [ -d "$PATCHES_DIR/$project" ] || continue
    if [ ! -d "$TOP/$project" ]; then
        echo "!! $project is missing in $TOP"
        exit 1
    fi
    if git -C "$TOP/$project" rev-parse --git-dir > /dev/null 2>&1; then
        if [ -n "$(git -C "$TOP/$project" status --porcelain --untracked-files=no)" ]; then
            echo "!! $project has uncommitted changes:"
            git -C "$TOP/$project" status --short --untracked-files=no
            echo "   Commit, stash or revert them before applying patches."
            exit 1
        fi
    fi
done

for project in $PROJECTS; do
    [ -d "$PATCHES_DIR/$project" ] || continue
    if git -C "$TOP/$project" rev-parse --git-dir > /dev/null 2>&1; then
        use_git=true
    else
        # e.g. .repo was deleted: the project is plain files, use patch(1)
        use_git=false
        echo "-- $project: not a git repository, using patch -p1"
    fi
    for patch in "$PATCHES_DIR/$project"/*.patch; do
        # git mailinfo unfolds wrapped headers and strips the [PATCH] prefix
        subject="$(git mailinfo /dev/null /dev/null < "$patch" | sed -n 's/^Subject: //p')"
        if $use_git; then
            # Treat a reverted patch as not applied: the original commit stays
            # in history after git revert, so check the newest matching commit.
            if git -C "$TOP/$project" log --format='%s' -n 200 | awk -v s="$subject" -v r="Revert \"$subject\"" '
                $0 == s { found=1; exit }
                $0 == r { exit }
                END { exit !found }'; then
                echo "-- $project: already applied: $subject"
                continue
            fi
            echo "++ $project: $subject"
            git -C "$TOP/$project" am -3 -q "$patch" || {
                echo "!! failed to apply $(basename "$patch") to $project"
                git -C "$TOP/$project" am --abort || true
                exit 1
            }
        else
            if [ -f "$PATCH_MARKER" ] && grep -qxF "$project: $subject" "$PATCH_MARKER"; then
                echo "-- $project: already applied: $subject"
                continue
            fi
            if patch -d "$TOP/$project" -p1 -R --dry-run -f -s < "$patch" > /dev/null 2>&1; then
                echo "-- $project: already applied: $subject"
                printf '%s: %s\n' "$project" "$subject" >> "$PATCH_MARKER"
                continue
            fi
            echo "++ $project: $subject"
            patch -d "$TOP/$project" -p1 -N -f -s --no-backup-if-mismatch < "$patch" || {
                echo "!! failed to apply $(basename "$patch") to $project"
                exit 1
            }
            printf '%s: %s\n' "$project" "$subject" >> "$PATCH_MARKER"
        fi
    done
done

echo "All kylevess patches applied."
