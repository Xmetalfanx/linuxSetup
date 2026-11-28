#!/usr/bin/env bash


# set -e: sets things to exit if any command in a pipe returns a non-zero exit
# status

# set -x: Enables a mode of the shell where all executed commands are printed
# to the terminal.  In your case it's clearly used for debugging, which is a
# typical use case for set -x : printing every command as it is executed may
# help you to visualize the control flow of the script if it is not
# functioning as expected.

# set -o: This setting prevents errors in a pipeline from being masked.
# If any command in a pipeline fails, that return code will be used as
# the return code of the whole pipeline. By default, the pipeline's return
# code is that of the last command even if it succeeds. Imagine finding
# a sorted list of matching lines in a file:

set -euo pipefail

function fix_worktree() {
    local main_worktree="$1"
    local development_worktree="$2"

    echo "Repairing Git worktree references..."
    echo "Main:        $main_worktree"
    echo "Development: $development_worktree"

    git -C "$main_worktree" worktree repair "$development_worktree"

    # Verify that Git can now access the development worktree.
    if ! git -C "$development_worktree" rev-parse --show-toplevel > /dev/null; then
        echo "ERROR: Development worktree verification failed." >&2
        return 1
    fi

    echo
    echo "Worktree repair successful."
    git -C "$main_worktree" worktree list
}

function determine_repo_location() {
    local data_root
    local repo_root=""
    local main_worktree=""
    local development_worktree=""

    # Check common mount locations.
    for data_root in \
        "/media/$USER/Data" \
        "/run/media/$USER/Data"
    do
        repo_root="$data_root/Personal/gitRepos/linuxSetup"
        main_worktree="$repo_root/master"
        development_worktree="$repo_root/development"

        # Make sure this looks like the expected repository.
        if [[ -d "$main_worktree/.git" &&
                -f "$development_worktree/.git" &&
                -d "$main_worktree/.git/worktrees/development" ]]; then
            break
        fi

        repo_root=""
    done

    if [[ -z "$repo_root" ]]; then
        echo "ERROR: Could not locate the expected linuxSetup worktrees." >&2
        return 1
    fi

    # Confirm that the main worktree is a valid Git repository.
    if ! git -C "$main_worktree" rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        echo "ERROR: Main repository is not accessible." >&2
        return 1
    fi

    fix_worktree "$main_worktree" "$development_worktree"
}

determine_repo_location
