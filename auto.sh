#!/usr/bin/env bash
set -euo pipefail

REPOS=(
    "oneclickvirt/lxc_amd64_images"
    "oneclickvirt/lxc_arm_images"
    "oneclickvirt/lxd_images"
    "oneclickvirt/incus_images"
    "oneclickvirt/docker"
    "oneclickvirt/pve_kvm_images"
    "oneclickvirt/pve_lxc_images"
    "oneclickvirt/kvm_images"
    "oneclickvirt/containerd"
    "oneclickvirt/podman"
)

RAW_LIST_SOURCES=(
    "https://raw.githubusercontent.com/ILLKX/Windows/master/README.md"
    "https://raw.githubusercontent.com/ILLKX/Windows-VirtIO/master/README.md"
    "https://sourceforge.net/projects/android-x86/rss"
    # SourceForge limits feeds to the 100 newest files, including changelogs
    # and checksums. Include the root for new releases and split older lines.
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOS14/FOSS"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOS14/OpenGApps"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOS15/FOSS"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOS15/Gapps"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOS16/FOSS"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOS16/Gapps"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOSZenith/FOSS"
    "https://sourceforge.net/projects/blissos-x86/rss?path=/Official/BlissOSZenith/Gapps"
    "https://raw.githubusercontent.com/oneclickvirt/pve/main/extra_scripts/configure_macos.sh"
    "https://raw.githubusercontent.com/oneclickvirt/pve/main/scripts/install_macos_images.sh"
)

MACOS_INSTALLER_REFS=(
    "https://github.com/oneclickvirt/macos/releases/download/images/high-sierra.iso.7z"
    "https://github.com/oneclickvirt/macos/releases/download/images/mojave.iso.7z"
    "https://github.com/oneclickvirt/macos/releases/download/images/catalina.iso.7z"
    "https://github.com/oneclickvirt/macos/releases/download/images/big-sur.iso.7z"
    "https://github.com/oneclickvirt/macos/releases/download/images/monterey.iso.7z"
    "https://github.com/oneclickvirt/macos/releases/download/images/ventura.iso.7z"
    "https://github.com/oneclickvirt/macos/releases/download/images/sonoma.iso.7z"
    "https://github.com/oneclickvirt/macos/releases/download/images/sequoia.iso.7z"
)

# The former OSDN mirror directory returns 404. Read the official SourceForge
# release feed above instead of repeatedly querying the retired mirror.
ANDROID_X86_DIRS=()
# Pinned ISO fallbacks for offline feeds. Retain each version, device and flavor.
ANDROID_X86_INSTALLER_REFS=(
    "https://sourceforge.net/projects/android-x86/files/Release%207.1/android-x86_64-7.1-r5-k419.iso/download"
    "https://sourceforge.net/projects/android-x86/files/Release%207.1/android-x86_64-7.1-r5.iso/download"
    "https://sourceforge.net/projects/android-x86/files/Release%208.1/android-x86_64-8.1-r6-k49.iso/download"
    "https://sourceforge.net/projects/android-x86/files/Release%208.1/android-x86_64-8.1-r6.iso/download"
    "https://sourceforge.net/projects/android-x86/files/Release%209.0/android-x86_64-9.0-r2-k49.iso/download"
    "https://sourceforge.net/projects/android-x86/files/Release%209.0/android-x86_64-9.0-r2.iso/download"
)

BLISSOS_INSTALLER_REFS=(
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Generic/Bliss-v14.10-x86_64-OFFICIAL-foss-20230704.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Generic/Bliss-v14.10.1-x86_64-OFFICIAL-foss-20240220.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Generic/Bliss-v14.10.2-x86_64-OFFICIAL-foss-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Generic/Bliss-v14.10.3-x86_64-OFFICIAL-foss-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Go/Bliss-Go-v14.10.1-x86_64-OFFICIAL-foss-20240116.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Go/Bliss-Go-v14.10.2-x86_64-OFFICIAL-foss-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Go/Bliss-Go-v14.10.3-x86_64-OFFICIAL-foss-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Surface/Bliss-Surface-v14.10.1-x86_64-OFFICIAL-foss-20240220.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Surface/Bliss-Surface-v14.10.2-x86_64-OFFICIAL-foss-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/FOSS/Surface/Bliss-Surface-v14.10.3-x86_64-OFFICIAL-foss-20241013.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Generic/Bliss-v14.10-x86_64-OFFICIAL-opengapps-20230704.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Generic/Bliss-v14.10.1-x86_64-OFFICIAL-opengapps-20240226.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Generic/Bliss-v14.10.2-x86_64-OFFICIAL-opengapps-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Generic/Bliss-v14.10.3-x86_64-OFFICIAL-opengapps-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Go/Bliss-Go-v14.10.1-x86_64-OFFICIAL-opengapps-20240220.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Go/Bliss-Go-v14.10.2-x86_64-OFFICIAL-opengapps-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Go/Bliss-Go-v14.10.3-x86_64-OFFICIAL-opengapps-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Surface/Bliss-Surface-v14.10.1-x86_64-OFFICIAL-opengapps-20240116.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Surface/Bliss-Surface-v14.10.2-x86_64-OFFICIAL-opengapps-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS14/OpenGApps/Surface/Bliss-Surface-v14.10.3-x86_64-OFFICIAL-opengapps-20241013.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Generic/Bliss-v15.8.6-x86_64-OFFICIAL-foss-20230703.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Generic/Bliss-v15.9-x86_64-OFFICIAL-foss-20240114.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Generic/Bliss-v15.9.1-x86_64-OFFICIAL-foss-20240602.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Generic/Bliss-v15.9.2-x86_64-OFFICIAL-foss-20241011.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Go/Bliss-Go-v15.9-x86_64-OFFICIAL-foss-20240116.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Go/Bliss-Go-v15.9.1-x86_64-OFFICIAL-foss-20240602.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Go/Bliss-Go-v15.9.2-x86_64-OFFICIAL-foss-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Surface/Bliss-Surface-v15.9-x86_64-OFFICIAL-foss-20240114.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Surface/Bliss-Surface-v15.9.1-x86_64-OFFICIAL-foss-20240602.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/FOSS/Surface/Bliss-Surface-v15.9.2-x86_64-OFFICIAL-foss-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Generic/Bliss-v15.8.6-x86_64-OFFICIAL-gapps-20230703.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Generic/Bliss-v15.9-x86_64-OFFICIAL-gapps-20240114.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Generic/Bliss-v15.9.1-x86_64-OFFICIAL-gapps-20240602.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Generic/Bliss-v15.9.2-x86_64-OFFICIAL-gapps-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Go/Bliss-Go-v15.9-x86_64-OFFICIAL-gapps-20240115.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Go/Bliss-Go-v15.9.1-x86_64-OFFICIAL-gapps-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Go/Bliss-Go-v15.9.2-x86_64-OFFICIAL-gapps-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Surface/Bliss-Surface-v15.9-x86_64-OFFICIAL-gapps-20240114.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Surface/Bliss-Surface-v15.9.1-x86_64-OFFICIAL-gapps-20240602.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS15/Gapps/Surface/Bliss-Surface-v15.9.2-x86_64-OFFICIAL-gapps-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Generic/Bliss-v16.9.4-x86_64-OFFICIAL-foss-20240211.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Generic/Bliss-v16.9.6-x86_64-OFFICIAL-foss-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Generic/Bliss-v16.9.7-x86_64-OFFICIAL-foss-20241011.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Go/Bliss-Go-v16.9.4-x86_64-OFFICIAL-foss-20240220.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Go/Bliss-Go-v16.9.5-x86_64-OFFICIAL-foss-20240529.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Go/Bliss-Go-v16.9.6-x86_64-OFFICIAL-foss-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Go/Bliss-Go-v16.9.7-x86_64-OFFICIAL-foss-20241011.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Surface/Bliss-Surface-v16.9.4-x86_64-OFFICIAL-foss-20240211.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Surface/Bliss-Surface-v16.9.5-x86_64-OFFICIAL-foss-20240526.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Surface/Bliss-Surface-v16.9.6-x86_64-OFFICIAL-foss-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/FOSS/Surface/Bliss-Surface-v16.9.7-x86_64-OFFICIAL-foss-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Generic/Bliss-v16.9.4-x86_64-OFFICIAL-gapps-20240220.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Generic/Bliss-v16.9.6-x86_64-OFFICIAL-gapps-20240602.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Generic/Bliss-v16.9.7-x86_64-OFFICIAL-gapps-20241011.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Go/Bliss-Go-v16.9.4-x86_64-OFFICIAL-gapps-20240211.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Go/Bliss-Go-v16.9.6-x86_64-OFFICIAL-gapps-20240602.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Go/Bliss-Go-v16.9.7-x86_64-OFFICIAL-gapps-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Surface/Bliss-Surface-v16.9.4-x86_64-OFFICIAL-gapps-20240211.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Surface/Bliss-Surface-v16.9.6-x86_64-OFFICIAL-gapps-20240603.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16/Gapps/Surface/Bliss-Surface-v16.9.7-x86_64-OFFICIAL-gapps-20241012.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOSZenith/FOSS/Generic/Bliss-Zenith-v16.9.4-x86_64-OFFICIAL-foss-20240218.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOSZenith/FOSS/Generic/Bliss-Zenith-v16.9.6-x86_64-OFFICIAL-foss-20240715.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOSZenith/Gapps/Generic/Bliss-Zenith-v16.9.4-x86_64-OFFICIAL-gapps-20240218.iso/download"
    "https://sourceforge.net/projects/blissos-x86/files/Official/BlissOSZenith/Gapps/Generic/Bliss-Zenith-v16.9.6-x86_64-OFFICIAL-gapps-20240715.iso/download"
)

API_ENDPOINTS=(
    "https://api.github.com"
    "https://githubapi.spiritlhl.workers.dev"
    "https://githubapi.spiritlhl.top"
)

OUTPUT_FILE="${OUTPUT_FILE:-images.txt}"
USER_AGENT="${USER_AGENT:-GitHub-Releases-Fetcher/1.0}"

EXCLUDE_PATTERNS=(
    "vagrant_2.3.8.dev-1_amd64.deb"
)

EXTRA_IMAGE_REFS=(
    "docker://spiritlhl/wds:10"
    "docker://spiritlhl/wds:2019"
    "docker://spiritlhl/wds:2022"
    "docker://dockurr/windows:11"
    "docker://dockurr/windows:11l"
    "docker://dockurr/windows:11e"
    "docker://dockurr/windows:10"
    "docker://dockurr/windows:10l"
    "docker://dockurr/windows:10e"
    "docker://dockurr/windows:8e"
    "docker://dockurr/windows:7u"
    "docker://dockurr/windows:vu"
    "docker://dockurr/windows:xp"
    "docker://dockurr/windows:2k"
    "docker://dockurr/windows:me"
    "docker://dockurr/windows:98"
    "docker://dockurr/windows:95"
    "docker://dockurr/windows:2025"
    "docker://dockurr/windows:core11"
    "docker://dockurr/windows:tiny10"
    "docker://dockurr/windows:tiny11"
    "docker://dockurr/windows:2022"
    "docker://dockurr/windows:2019"
    "docker://dockurr/windows:2016"
    "docker://dockurr/windows:2012"
    "docker://dockurr/windows:2008"
    "docker://dockurr/windows:2003"
    "docker://redroid/redroid:10.0.0-latest"
    "docker://redroid/redroid:11.0.0-latest"
    "docker://redroid/redroid:12.0.0-latest"
    "docker://redroid/redroid:12.0.0_64only-latest"
    "docker://redroid/redroid:13.0.0-latest"
    "docker://redroid/redroid:13.0.0_64only-latest"
    "docker://redroid/redroid:14.0.0-latest"
    "docker://redroid/redroid:14.0.0_64only-latest"
    "docker://redroid/redroid:15.0.0-latest"
    "docker://redroid/redroid:15.0.0_64only-latest"
    "docker://redroid/redroid:16.0.0-latest"
    "docker://redroid/redroid:16.0.0_64only-latest"
    "docker://redroid/redroid:8.1.0-latest"
    "docker://redroid/redroid:9.0.0-latest"
    "docker://budtmo/docker-android:emulator_10.0"
    "docker://budtmo/docker-android:emulator_11.0"
    "docker://budtmo/docker-android:emulator_12.0"
    "docker://budtmo/docker-android:emulator_13.0"
    "docker://budtmo/docker-android:emulator_14.0"
    "docker://budtmo/docker-android:emulator_9.0"
    "docker://budtmo/docker-android:emulator_playstore_11.0"
    "docker://budtmo/docker-android:emulator_playstore_12.0"
    "docker://budtmo/docker-android:emulator_playstore_13.0"
    "docker://budtmo/docker-android:emulator_playstore_14.0"
    "docker://ghcr.io/tiann/idroid:latest"
    "docker://ghcr.io/tiann/idroid:v0.5"
    "docker://ghcr.io/tiann/idroid:v0.6"
    "docker://ghcr.io/tiann/idroid:v0.7"
    "docker://ghcr.io/tiann/idroid:v0.7.1"
    "docker://ghcr.io/tiann/idroid:v0.8"
    "docker://ghcr.io/tiann/idroid:v0.9"
    "docker://ghcr.io/tiann/idroid:v0.10"
    "docker://ghcr.io/tiann/idroid:v0.11.0"
    "docker://ghcr.io/tiann/idroid:v0.12.0"
    "docker://ghcr.io/tiann/idroid:v0.13.0"
    "docker://ghcr.io/tiann/idroid:v0.14.0"
    "docker://ghcr.io/tiann/idroid:v0.14.1"
    "docker://ghcr.io/tiann/idroid:v0.15.0"
    "docker://ghcr.io/tiann/idroid:v0.15.1"
    "docker://ghcr.io/tiann/idroid:v0.15.2"
    "docker://dockurr/macos:11"
    "docker://dockurr/macos:12"
    "docker://dockurr/macos:13"
    "docker://dockurr/macos:14"
    "docker://dockurr/macos:15"
    "docker://dockurr/macos:26"
)

log() {
    printf '[images_auto_list] %s\n' "$*" >&2
}

require_command() {
    local name="$1"
    if ! command -v "$name" >/dev/null 2>&1; then
        log "ERROR: missing required command: $name"
        exit 1
    fi
}

release_api_json() {
    local url="$1"
    # Never send the workflow credential through a mirror or follow an
    # authenticated request to an unrelated host. Keep public fallbacks.
    if [[ "$url" == https://api.github.com/repos/oneclickvirt/* && -n "${CATALOG_GITHUB_TOKEN:-}" ]]; then
        printf 'Authorization: Bearer %s\n' "$CATALOG_GITHUB_TOKEN" |
            curl -fsS --connect-timeout 10 --max-time 45 --retry 2 -H @- -H "User-Agent: ${USER_AGENT}" "$url"
    else
        curl -fsSL --connect-timeout 10 --max-time 45 --retry 2 -H "User-Agent: ${USER_AGENT}" "$url"
    fi
}

test_api_endpoint() {
    local endpoint="$1"
    local test_url="${endpoint}/repos/oneclickvirt/lxc_amd64_images"

    release_api_json "${test_url}" |
        jq -e '.full_name? == "oneclickvirt/lxc_amd64_images" or .name? == "lxc_amd64_images"' >/dev/null
}

get_working_api() {
    local endpoint
    for endpoint in "${API_ENDPOINTS[@]}"; do
        if test_api_endpoint "$endpoint"; then
            printf '%s\n' "$endpoint"
            return 0
        fi
    done
    return 1
}

should_exclude_url() {
    local url="$1"
    local pattern
    for pattern in "${EXCLUDE_PATTERNS[@]}"; do
        if [[ "$url" == *"$pattern"* ]]; then
            return 0
        fi
    done
    return 1
}

emit_repo_download_urls() {
    local repo="$1"
    local api_base="$2"
    local page=1

    while true; do
        local url="${api_base}/repos/${repo}/releases?per_page=100&page=${page}"
        local releases_data
        if ! releases_data=$(release_api_json "$url"); then
            log "WARN: failed to fetch releases for ${repo} from page ${page}"
            return 1
        fi

        local release_count
        if ! release_count=$(jq -er 'if type == "array" and all(.[]; (.assets | type) == "array") then length else error("invalid releases") end' <<<"$releases_data"); then
            log "WARN: invalid releases for $repo on page $page"
            return 1
        fi
        if [ "$release_count" -eq 0 ]; then
            break
        fi

        jq -r '
            .[] |
            select(.tag_name != "processed" and .tag_name != "legacy-archived" and .tag_name != null) |
            select(.draft != true and .prerelease != true) |
            # During promotion the previous asset can briefly be visible
            # only under its backup name. Fall back to the entire previous
            # producer snapshot, without ever publishing temporary URLs.
            [.assets[]? | select(.state == "uploaded" and (.size // 0) > 0) | .name] as $live |
            if any($live[]; (. // "") | test("[.]ci-backup-") and
                (split(".ci-backup-")[0] as $original | $live | index($original) == null))
            then error("release is being replaced") else . end |
            .assets[]? |
            select(.state == "uploaded" and (.size // 0) > 0) |
            select((.name // "" | test("\\.ci-(stage|backup)-")) | not) |
            .browser_download_url // empty
        ' <<<"${releases_data}" | while IFS= read -r download_url; do
            if [ -n "$download_url" ] && ! should_exclude_url "$download_url"; then
                printf '%s\n' "$download_url"
            fi
        done || return 1

        if (( release_count < 100 )); then break; fi
        page=$((page + 1))
        if (( page > 100 )); then return 1; fi
    done
}

# Keep a complete per-repository snapshot. A failed page must not publish
# the preceding pages alone. A successful refresh may retire old releases.
append_repo_snapshot() {
    local repo="$1" endpoint="$2" target="$3" fresh cached
    if fresh=$(emit_repo_download_urls "$repo" "$endpoint") && [[ -n "$fresh" ]]; then
        printf '%s\n' "$fresh" >>"$target"
        return
    fi
    if [[ -s "$OUTPUT_FILE" ]] && cached=$(awk -v prefix="https://github.com/$repo/releases/download/" '
        index($0,prefix)==1 && $0 !~ /[.]ci-(stage|backup)-/ &&
            index($0,prefix "processed/")!=1 && index($0,prefix "legacy-archived/")!=1 { print }
    ' "$OUTPUT_FILE") && [[ -n "$cached" ]]; then
        log "WARN: keeping the last published entries for $repo"
        printf '%s\n' "$cached" >>"$target"
        return
    fi
    log "ERROR: no valid release snapshot for $repo"
    return 1
}

# A successful HTTP response may still be an empty or truncated README.
# Keep the last published list for that Windows source on transient failures.
filter_windows_urls() {
    awk -v base="$1" '
        { sub(/^https:\/\/download[.]testip[.]xyz\/Windows-VirtIO\//, "https://download.testip.xyz/windows-virtio/") }
        index($0, base) == 1 && /[.]iso$/ && !seen[$0]++ {print; found=1}
        END {exit !found}'
}

emit_windows_urls() {
    local source_url="$1" prefix urls
    case "$source_url" in
        */ILLKX/Windows/*) prefix='https://download.testip.xyz/windows/' ;;
        # The upstream index is case-sensitive. The published directory is
        # lowercase even though its GitHub repository name uses capitals.
        */ILLKX/Windows-VirtIO/*) prefix='https://download.testip.xyz/windows-virtio/' ;;
        *) return 1 ;;
    esac
    if urls=$(emit_urls_from_text_source "$source_url" | filter_windows_urls "$prefix") && [[ -n "$urls" ]]; then
        printf '%s\n' "$urls"
        return 0
    fi
    log "WARN: no installers from $source_url, using previous publication for $prefix"
    [[ -s "$OUTPUT_FILE" ]] || return 1
    filter_windows_urls "$prefix" < "$OUTPUT_FILE"
}

emit_urls_from_text_source() {
    local source_url="$1"
    local content

    if ! content=$(curl -fsSL --retry 2 --retry-max-time 50 --connect-timeout 10 --max-time 30 -H "User-Agent: ${USER_AGENT}" "$source_url"); then
        log "WARN: failed to fetch raw list source: ${source_url}"
        return 1
    fi

    { grep -Eo '(https?://|download\.testip\.xyz/)[^[:space:]<>"'\''\)]*\.(iso|iso\.7z)(/download|\?[^[:space:]<>"'\''\)]*)?' <<<"${content}" || [[ $? -eq 1 ]]; } |
        sed -E 's#^download\.testip\.xyz/#https://download.testip.xyz/#I'
}

# Only include OS selectors with a public runtime. Build tags, SHA aliases,
# older single-architecture ReDroid images and prereleases are not selectors.
emit_runtime_urls() {
    local repo page response
    for repo in redroid/redroid budtmo/docker-android; do
        for page in {1..10}; do
            response=$(curl -fsSL --connect-timeout 8 --max-time 25 \
                "https://hub.docker.com/v2/repositories/$repo/tags?page_size=100&page=$page") || break
            jq -r --arg repo "$repo" '
                .results[]? |
                [.images[]? | select(.os == "linux") | .architecture] as $arches |
                select($arches | index("amd64")) |
                select(if $repo == "redroid/redroid"
                    then (.name | test("^[0-9]+[.][0-9]+[.][0-9]+(_64only)?-latest$")) and ($arches | index("arm64"))
                    else (.name | test("^emulator_(playstore_)?[0-9]+[.][0-9]+$")) end) |
                "docker://" + $repo + ":" + .name' <<<"$response" || break
            jq -e '.next' <<<"$response" >/dev/null || break
        done
    done
    # A failed or empty registry response must not drop newer releases from
    # yesterday's catalogue. Only reuse numeric iDroid tags, never arbitrary URLs.
    if ! emit_idroid_urls; then
        if [[ -s "$OUTPUT_FILE" ]]; then
            grep -E '^docker://ghcr[.]io/tiann/idroid:v[0-9]+[.][0-9]+([.][0-9]+)?$' "$OUTPUT_FILE" || return 1
            log "WARN: iDroid registry unavailable, retaining previously published tags"
        else
            return 1
        fi
    fi
}

emit_idroid_urls() {
    local token response
    # Use actual published GHCR tags, not GitHub releases without an image.
    token=$(curl -fsS --max-time 15 'https://ghcr.io/token?service=ghcr.io&scope=repository:tiann/idroid:pull' |
        jq -er '.token | select(test("^[A-Za-z0-9_./+=-]+$"))') || return 1
    response=$(printf 'header = "Authorization: Bearer %s"\n' "$token" |
        curl -fsS --max-time 20 -K - 'https://ghcr.io/v2/tiann/idroid/tags/list?n=1000') || return 1
    jq -er '.tags[]? | strings | select(test("^v[0-9]+[.][0-9]+([.][0-9]+)?$")) | "docker://ghcr.io/tiann/idroid:" + .' <<<"$response"
}

# Keep the newest dated build of each official Bliss OS release, flavor
# and hardware variant. Ignore text files, archives and 32-bit Android.
filter_catalogue() {
    LC_ALL=C awk '
        /\/opencore[.]iso([?#]|$|\/download)/ || /\/android-x86-[0-9]/ { next }
        /^https:\/\/sourceforge[.]net\/projects\/android-x86\// {
            if ($0 ~ /\/files\/Release%20[0-9.]+\/android-x86_64-[0-9.]+-r[0-9]+(-k[0-9]+)?[.]iso\/download$/) print
            next
        }
        /^https:\/\/sourceforge[.]net\/projects\/blissos-x86\// {
            if ($0 !~ /\/files\/Official\/BlissOS([0-9]+|Zenith)\/(FOSS|OpenGApps|Gapps|Vanilla)\/(Generic|Go|Surface)\/Bliss(-Go|-Surface|-Zenith)?-v[0-9.]+-x86_64-OFFICIAL-(foss|opengapps|gapps|vanilla)-[0-9]+[.]iso\/download$/) next
            key=$0
            sub(/-[0-9]+[.]iso\/download$/, "", key)
            if (length($0)-length(key) == 22 && $0 > selected[key]) selected[key]=$0
            next
        }
        { print }
        END { for (k in selected) print selected[k] }
    ' | LC_ALL=C sort -u
}

emit_android_x86_urls() {
    local dir_url="$1"
    local content

    if ! content=$(curl -fsSL --connect-timeout 10 --max-time 30 -H "User-Agent: ${USER_AGENT}" "$dir_url"); then
        log "WARN: failed to fetch Android-x86 directory: ${dir_url}"
        return 1
    fi

    grep -Eo 'href="[^"]+\.iso"' <<<"${content}" |
        sed -E 's/^href="//; s/"$//' |
        while IFS= read -r href; do
            if [[ "$href" == http://* || "$href" == https://* ]]; then
                printf '%s\n' "$href"
            else
                printf '%s%s\n' "$dir_url" "$href"
            fi
        done
}

main() {
    require_command curl
    require_command jq
    require_command grep
    require_command sed
    require_command sort

    log "Testing GitHub API endpoints"
    local working_api
    if ! working_api=$(get_working_api); then
        log "ERROR: no GitHub API endpoint is available"
        exit 1
    fi
    log "Using API endpoint: ${working_api}"

    local tmp_file
    catalog_work=$(mktemp -d "${OUTPUT_FILE}.work.XXXXXXXX")
    trap 'rm -rf -- "$catalog_work"' EXIT
    tmp_file="$catalog_work/inputs"
    : >"$tmp_file"

    local repo
    local failed_repos=0
    for repo in "${REPOS[@]}"; do
        log "Processing repository: ${repo}"
        if ! append_repo_snapshot "$repo" "$working_api" "$tmp_file"; then
            exit 1
        fi
        sleep 1
    done

    local source_url
    for source_url in "${RAW_LIST_SOURCES[@]}"; do
        log "Processing raw image source: ${source_url}"
        if [[ "$source_url" == */ILLKX/Windows* ]]; then
            if ! emit_windows_urls "$source_url" >>"${tmp_file}"; then
                log "ERROR: no usable installers for $source_url"
                exit 1
            fi
        elif ! emit_urls_from_text_source "$source_url" >>"${tmp_file}"; then
            failed_repos=$((failed_repos + 1))
        fi
        sleep 1
    done

    local android_dir
    for android_dir in "${ANDROID_X86_DIRS[@]}"; do
        log "Processing Android-x86 mirror directory: ${android_dir}"
        if ! emit_android_x86_urls "$android_dir" >>"${tmp_file}"; then
            failed_repos=$((failed_repos + 1))
        fi
        sleep 1
    done

    if ! emit_runtime_urls >>"$tmp_file"; then
        log "WARN: runtime discovery incomplete, keeping pinned runtime references"
    fi
    log "Adding installer and special runtime image references"
    printf '%s\n' "${MACOS_INSTALLER_REFS[@]}" "${ANDROID_X86_INSTALLER_REFS[@]}" \
        "${BLISSOS_INSTALLER_REFS[@]}" "${EXTRA_IMAGE_REFS[@]}" >>"${tmp_file}"

    if [ ! -s "$tmp_file" ]; then
        log "ERROR: no image URLs were generated"
        exit 1
    fi

    # OpenCore is a boot accessory, not an operating system. Only the
    # x86_64 builds of Android-x86 can be offered as amd64 installers.
    filter_catalogue <"$tmp_file" >"$catalog_work/complete"
    [[ -s "$catalog_work/complete" ]] || { log "ERROR: empty final catalogue"; exit 1; }
    mv -f -- "$catalog_work/complete" "$OUTPUT_FILE"

    local url_count
    url_count=$(wc -l <"$OUTPUT_FILE" | tr -d ' ')
    local special_count
    special_count=$(grep -c '^docker://' "$OUTPUT_FILE" || true)
    local installer_count
    installer_count=$(grep -Eci '\.(iso|iso\.7z)(/download)?(\?|$)' "$OUTPUT_FILE" || true)

    log "Generated ${url_count} image entries"
    log "Included ${special_count} Docker special runtime entries"
    log "Included ${installer_count} installer ISO entries"
    if [ "$failed_repos" -gt 0 ]; then
        log "WARN: ${failed_repos} repositories failed; generated list still includes available entries"
    fi
    log "Saved result to: ${OUTPUT_FILE}"
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
    main "$@"
fi
