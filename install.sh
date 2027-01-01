#!/usr/bin/env bash
# Install the tested release without changing the caller's working directory.
set -euo pipefail
umask 077

# Update these together after publishing a release. Hash the raw, tagged files.
version=2.1.0
launcher_sha=1eab5b67e33ca72cbe90823639dcbf2c358976f57fc62724dec8ead35dc77a88
manager_sha=2bf4730156a5830826083c07f2cd73120f5c06f8c164834a4631bb4fd7ba405f
base="https://raw.githubusercontent.com/B3hnamR/XHTTPRelayECO/$version"
root="${XDG_DATA_HOME:-$HOME/.local/share}/XHTTPRelayECO"
dest="$root/$version"

die() { printf 'Installer: %s\n' "$*" >&2; exit 1; }

verify() {
    local dir=$1
    [[ -f "$dir/manager.sh" && -f "$dir/XHTTPRelayDeploy.ps1" ]] || return 1
    (
        cd "$dir" || exit 1
        printf '%s  manager.sh\n%s  XHTTPRelayDeploy.ps1\n' "$launcher_sha" "$manager_sha" |
            "${checksum[@]}" -c - >/dev/null
    )
}

main() {
    case "$(uname -s)" in
        Linux|Darwin) ;;
        *) die 'Use this installer on Linux or macOS.' ;;
    esac
    [[ "$root" = /* ]] || die 'HOME and XDG_DATA_HOME must be absolute paths.'
    if command -v sha256sum >/dev/null; then
        checksum=(sha256sum)
    elif command -v shasum >/dev/null; then
        checksum=(shasum -a 256)
    else
        die 'Install sha256sum or shasum to verify the release.'
    fi

    if [[ -e "$dest" || -L "$dest" ]]; then
        verify "$dest" || die "Local files differ from v$version. Back up or move $dest and retry."
    else
        command -v curl >/dev/null || die 'Install curl and try again.'
        mkdir -p "$root"
        stage=$(mktemp -d "$root/.install.XXXXXXXX")
        trap 'rm -rf -- "$stage"' EXIT
        printf 'Installing XHTTP Relay v%s\n' "$version"
        for file in manager.sh XHTTPRelayDeploy.ps1; do
            curl -fsSL --proto '=https' --retry 2 --connect-timeout 15 --max-time 90 \
                "$base/$file" -o "$stage/$file" || die "Download failed for $file."
        done
        verify "$stage" || die 'Release checksum mismatch. No files installed.'
        chmod 700 "$stage/manager.sh"
        mv "$stage" "$dest"
        trap - EXIT
    fi

    printf 'Starting XHTTP Relay v%s from %s\n' "$version" "$dest"
    exec bash "$dest/manager.sh" "$@"
}

# Keep stdin attached to the terminal for the manager's interactive prompts.
main "$@"
