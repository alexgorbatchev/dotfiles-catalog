default: check

check:
    bun run check

fmt:
    bun run fmt

fmt-check:
    bun run fmt:check

fix:
    bun run fix

run:
    bun run validate

run-ai:
    AGENT=1 bun run validate

test:
    bun run test

sdk:
    #!/usr/bin/env bash
    set -euo pipefail
    revision=f0243ea9dd9626404990a0ad6d9fb83a32448d63
    if [ ! -e .tmp/installer ]; then
        mkdir -p .tmp
        git clone git@github.com:alexgorbatchev/dotfiles.git .tmp/installer
        git -C .tmp/installer checkout --detach "$revision"
    fi
    if [ "$(git -C .tmp/installer rev-parse HEAD)" != "$revision" ] || [ -n "$(git -C .tmp/installer status --porcelain)" ]; then
        echo '.tmp/installer must be clean and at the pinned installer revision' >&2
        exit 1
    fi
    cd .tmp/installer && bun install --frozen-lockfile && go run scripts/build/main.go --assets-only

# Prepare dependencies for local development.
setup:
    bun install --frozen-lockfile
    just sdk

# Remove ignored, reinstallable outputs and expired scratch files
clean:
    #!/bin/sh
    set -eu
    git config --no-includes --file .cleanup --list >/dev/null
    targets=$(git config --no-includes --file .cleanup --get-all clean.path) || test "$?" -eq 1
    printf '%s\n' "$targets" | while IFS= read -r target; do
        case "$target" in
            '') continue ;;
            /*|../*|*/../*|*/..|..|.|./*|*/./*) exit 1 ;;
            */) [ -d "$target" ] && [ ! -L "${target%/}" ] || continue ;;
            *) [ -f "$target" ] && [ ! -L "$target" ] || continue ;;
        esac
        git --literal-pathspecs clean -fdX -- "$target"
    done
    if [ -d .tmp ] && [ ! -L .tmp ] && git check-ignore -q -- .tmp/; then
        find .tmp -xdev -mindepth 1 -maxdepth 1 -type f -mtime +0 -ctime +0 \
            -exec git --literal-pathspecs clean -fX -- {} +
    fi
