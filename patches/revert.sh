#!/bin/bash
#
# Copyright (C) 2026 The LineageOS Project
#
# SPDX-License-Identifier: Apache-2.0
#
# Removes the kylevess patches from a LineageOS 16.0 tree.
# Patches are removed in reverse order; patches that are not applied are
# skipped. Safe to run again.

set -e

PATCHES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TOP="${ANDROID_BUILD_TOP:-$(cd "$PATCHES_DIR/../../../.." && pwd)}"
# Only used for plain-file projects (no .git), mirroring apply.sh.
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

patch_subject() {
    git mailinfo /dev/null /dev/null < "$1" | sed -n 's/^Subject: //p'
}

# Print the commit hash of the patch if it is currently applied. A newer
# "Revert \"<subject>\"" commit means the patch is not applied.
applied_commit() {
    local project="$1" subject="$2"
    git -C "$TOP/$project" log --format='%H %s' -n 500 | awk -v s="$subject" -v r="Revert \"$subject\"" '
        {
            subj = substr($0, 42)
            if (subj == s) { print substr($0, 1, 40); exit }
            if (subj == r) { exit }
        }'
}

remove_marker_line() {
    local line="$1"
    [ -f "$PATCH_MARKER" ] || return 0
    awk -v line="$line" '$0 != line' "$PATCH_MARKER" > "$PATCH_MARKER.tmp"
    mv "$PATCH_MARKER.tmp" "$PATCH_MARKER"
    if ! grep -q '[^[:space:]]' "$PATCH_MARKER"; then
        rm -f "$PATCH_MARKER"
    fi
}

# Refuse to start if any git-backed project has uncommitted changes or an
# operation in progress, so reverts cannot clobber local work.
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
            echo "   Commit, stash or revert them before removing patches."
            exit 1
        fi
        gitdir="$(git -C "$TOP/$project" rev-parse --absolute-git-dir 2>/dev/null || \
                  git -C "$TOP/$project" rev-parse --git-dir)"
        if [ -d "$gitdir/rebase-apply" ] || [ -d "$gitdir/rebase-merge" ] || \
           [ -f "$gitdir/REVERT_HEAD" ]; then
            echo "!! $project has an in-progress git operation"
            echo "   Finish or abort it before removing patches."
            exit 1
        fi
    fi
done

for project in $PROJECTS; do
    [ -d "$PATCHES_DIR/$project" ] || continue
    if git -C "$TOP/$project" rev-parse --git-dir > /dev/null 2>&1; then
        use_git=true
    else
        use_git=false
        echo "-- $project: not a git repository, using patch -R -p1"
    fi

    patch_files=()
    patch_subjects=()
    patch_hashes=()
    for patch in "$PATCHES_DIR/$project"/*.patch; do
        [ -f "$patch" ] || continue
        subject="$(patch_subject "$patch")"
        patch_files+=("$patch")
        patch_subjects+=("$subject")
        if $use_git; then
            patch_hashes+=("$(applied_commit "$project" "$subject")")
        fi
    done

    if $use_git; then
        applied_count=0
        applied_hashes=()
        for i in "${!patch_files[@]}"; do
            if [ -n "${patch_hashes[$i]}" ]; then
                applied_count=$((applied_count + 1))
                applied_hashes+=("${patch_hashes[$i]}")
            fi
        done

        if [ "$applied_count" -eq 0 ]; then
            for ((i=${#patch_files[@]}-1; i>=0; i--)); do
                echo "-- $project: not applied: ${patch_subjects[$i]}"
            done
            continue
        fi

        # If the patch commits are exactly the top commits of the branch,
        # drop them cleanly instead of leaving revert commits behind.
        can_reset=true
        if ! git -C "$TOP/$project" rev-parse --verify -q "HEAD~$applied_count" > /dev/null; then
            can_reset=false
        else
            expected=""
            for ((j=${#applied_hashes[@]}-1; j>=0; j--)); do
                expected+="${applied_hashes[$j]}"$'\n'
            done
            actual="$(git -C "$TOP/$project" rev-list --first-parent -n "$applied_count" HEAD)"$'\n'
            [ "$actual" = "$expected" ] || can_reset=false
        fi

        if $can_reset; then
            git -C "$TOP/$project" reset --hard -q "HEAD~$applied_count"
            for ((i=${#patch_files[@]}-1; i>=0; i--)); do
                if [ -n "${patch_hashes[$i]}" ]; then
                    echo "-- $project: reverted: ${patch_subjects[$i]}"
                else
                    echo "-- $project: not applied: ${patch_subjects[$i]}"
                fi
            done
        else
            # Other commits sit on top of the patch commits; revert them in
            # reverse order rather than rewriting history.
            for ((i=${#patch_files[@]}-1; i>=0; i--)); do
                if [ -z "${patch_hashes[$i]}" ]; then
                    echo "-- $project: not applied: ${patch_subjects[$i]}"
                    continue
                fi
                echo "-- $project: reverting: ${patch_subjects[$i]}"
                if ! git -C "$TOP/$project" revert --no-edit "${patch_hashes[$i]}" > /dev/null; then
                    echo "!! failed to revert ${patch_subjects[$i]} in $project"
                    git -C "$TOP/$project" revert --abort > /dev/null 2>&1 || true
                    exit 1
                fi
                echo "-- $project: reverted: ${patch_subjects[$i]}"
            done
        fi
    else
        for ((i=${#patch_files[@]}-1; i>=0; i--)); do
            patch="${patch_files[$i]}"
            subject="${patch_subjects[$i]}"
            marker_line="$project: $subject"
            if { [ -f "$PATCH_MARKER" ] && grep -qxF "$marker_line" "$PATCH_MARKER"; } || \
               patch -d "$TOP/$project" -p1 -R --dry-run -f -s < "$patch" > /dev/null 2>&1; then
                echo "-- $project: reverting: $subject"
                if ! patch -d "$TOP/$project" -p1 -R -f -s --no-backup-if-mismatch < "$patch"; then
                    echo "!! failed to revert $(basename "$patch") in $project"
                    exit 1
                fi
                remove_marker_line "$marker_line"
                echo "-- $project: reverted: $subject"
            else
                echo "-- $project: not applied: $subject"
            fi
        done
    fi
done

echo "All kylevess patches removed."
