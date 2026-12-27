#!/usr/bin/env bash
set -euo pipefail
repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
# shellcheck source=/dev/null
source "$repo_root/auto.sh"
curl() {
    if [[ "${!#}" == *'page=1' ]]; then
        cat <<'JSON'
[
 {"tag_name":"ubuntu","draft":false,"prerelease":false,"assets":[
  {"name":"ubuntu.zip","state":"uploaded","size":123,"browser_download_url":"https://example.test/ubuntu.zip"},
  {"name":"ubuntu.zip.ci-stage-42","state":"uploaded","size":123,"browser_download_url":"https://example.test/staged"},
  {"name":"ubuntu.zip.ci-backup-42","state":"uploaded","size":123,"browser_download_url":"https://example.test/backup"},
  {"name":"empty.zip","state":"uploaded","size":0,"browser_download_url":"https://example.test/empty"},
  {"name":"pending.zip","state":"new","size":123,"browser_download_url":"https://example.test/pending"}]},
 {"tag_name":"legacy-archived","assets":[{"name":"old.zip","state":"uploaded","size":123,"browser_download_url":"https://example.test/archived"}]},
 {"tag_name":"processed","assets":[{"name":"old.zip","state":"uploaded","size":123,"browser_download_url":"https://example.test/processed"}]},
 {"tag_name":"next","prerelease":true,"assets":[{"name":"old.zip","state":"uploaded","size":123,"browser_download_url":"https://example.test/prerelease"}]},
 {"tag_name":"draft","draft":true,"assets":[{"name":"old.zip","state":"uploaded","size":123,"browser_download_url":"https://example.test/draft"}]}
]
JSON
    else printf '[]\n'; fi
}
result=$(emit_repo_download_urls oneclickvirt/incus_images https://api.test)
[[ "$result" == https://example.test/ubuntu.zip ]] || { printf 'unsafe release filter: %s\n' "$result" >&2; exit 1; }
# shellcheck disable=SC2154
[[ " ${REPOS[*]} " == *' oneclickvirt/pve_lxc_images '* ]]
echo 'Published release and staging filter tests passed'

curl() { printf '<rss><link>https://sourceforge.net/projects/android-x86/files/Release%%209.0/android-x86_64-9.0-r2.iso/download</link></rss>\n'; }
result=$(emit_urls_from_text_source https://feed.test)
[[ "$result" == https://sourceforge.net/projects/android-x86/files/Release%209.0/android-x86_64-9.0-r2.iso/download ]]
curl() { printf 'valid source without any installer links\n'; }
result=$(emit_urls_from_text_source https://feed.test)
[[ -z "$result" ]]
echo 'Official Android feed and empty-source fallback tests passed'

# Run the actual generator offline. The feed can include firmware, 32-bit
# installers and duplicate entries, or be unreachable.
(
    fixture_dir=$(mktemp -d)
    trap 'rm -rf "$fixture_dir"' EXIT
    OUTPUT_FILE="$fixture_dir/images.txt"
    REPOS=(oneclickvirt/test)
    # Assigned here and consumed by main in the sourced auto.sh.
    # shellcheck disable=SC2034
    RAW_LIST_SOURCES=(test)
    get_working_api() { echo https://api.test; }
    emit_runtime_urls() { return 1; }
    emit_repo_download_urls() { echo 'https://example.org/alpine.tar.gz'; }
    sleep() { :; }
    for state in online offline; do
        emit_urls_from_text_source() {
            [[ "$state" == online ]] || return 1
            echo 'https://example.org/EFI/opencore.iso'
            echo 'https://example.org/android-x86-9.0-r2.iso/download'
            echo 'https://sourceforge.net/projects/android-x86/files/Release%209.0/android-x86_64-9.0-r2.iso/download'
        }
        (main)
        for url in "${EXTRA_IMAGE_REFS[@]}" "${ANDROID_X86_INSTALLER_REFS[@]}" \
            "${BLISSOS_INSTALLER_REFS[@]}" "${MACOS_INSTALLER_REFS[@]}"; do
            if [[ $(grep -Fxc "$url" "$OUTPUT_FILE") != 1 ]]; then
                printf 'mobile/special image reference missing or duplicated in %s: %s\n' "$state" "$url" >&2
                exit 1
            fi
        done
        if grep -Eq 'opencore[.]iso|/android-x86-9[.]' "$OUTPUT_FILE"; then exit 1; fi
    done
)
echo 'Mobile runtimes and installer fallback tests passed'

# The public RSS is limited to 100 files and includes .iso.sha256,
# multiple dates per flavor, and hardware-specific builds.
prefix=https://sourceforge.net/projects/blissos-x86/files/Official/BlissOS16
old="$prefix/FOSS/Generic/Bliss-v16.9.7-x86_64-OFFICIAL-foss-20240910.iso/download"
new="$prefix/FOSS/Generic/Bliss-v16.9.7-x86_64-OFFICIAL-foss-20241011.iso/download"
other="$prefix/Gapps/Generic/Bliss-v16.9.7-x86_64-OFFICIAL-gapps-20241011.iso/download"
go="$prefix/FOSS/Go/Bliss-Go-v16.9.7-x86_64-OFFICIAL-foss-20241011.iso/download"
got=$(printf '%s\n' "$old" "$new" "$other" "$go" "$old" "${new%/download}.sha256/download" "${new/x86_64/arm64}" "${new/Official/Archive}" | filter_catalogue)
[[ "$got" == "$(printf '%s\n' "$new" "$other" "$go" | LC_ALL=C sort)" ]]
[[ $(printf '%s\n' "${BLISSOS_INSTALLER_REFS[@]}" | filter_catalogue | wc -l) -ge 64 ]]
[[ $(printf '%s\n' "${ANDROID_X86_INSTALLER_REFS[@]}" | filter_catalogue | wc -l) -ge 6 ]]
expected_macos_versions=$(printf '%s\n' docker://dockurr/macos:11 docker://dockurr/macos:12 docker://dockurr/macos:13 docker://dockurr/macos:14 docker://dockurr/macos:15 docker://dockurr/macos:26 | LC_ALL=C sort)
actual_macos_versions=$(printf '%s\n' "${EXTRA_IMAGE_REFS[@]}" | grep '^docker://dockurr/macos:' | LC_ALL=C sort)
[[ "$actual_macos_versions" == "$expected_macos_versions" ]]
[[ $(printf '%s\n' "${MACOS_INSTALLER_REFS[@]}" | wc -l | tr -d ' ') == 8 ]]
curl() {
    case "${!#}" in
        *redroid/redroid*) echo '{"results":[{"name":"18.0.0-latest","images":[{"os":"linux","architecture":"arm64"},{"os":"linux","architecture":"amd64"}]},{"name":"19.0.0-latest","images":[{"os":"linux","architecture":"arm64"}]}]}' ;;
        *docker-android*) echo '{"results":[{"name":"emulator_playstore_15.0","images":[{"os":"linux","architecture":"amd64"}]},{"name":"emulator_14.0_v123","images":[{"os":"linux","architecture":"amd64"}]}]}' ;;
        *ghcr.io/token*) echo '{"token":"mock"}' ;;
        *ghcr.io/v2*) cat >/dev/null; echo '{"tags":["latest","v0.20.0","sha-123","0.20","v1-beta"]}' ;;
        *) return 1 ;;
    esac
}
result=$(emit_runtime_urls)
[[ "$result" == $'docker://redroid/redroid:18.0.0-latest\ndocker://budtmo/docker-android:emulator_playstore_15.0\ndocker://ghcr.io/tiann/idroid:v0.20.0' ]]
echo 'Variant selection and multi-architecture runtime tests passed'

(
    OUTPUT_FILE=$(mktemp)
    trap 'rm -f "$OUTPUT_FILE"' EXIT
    printf '%s\n' https://download.testip.xyz/windows/old.iso https://download.testip.xyz/Windows-VirtIO/other.iso > "$OUTPUT_FILE"
    src='https://raw.githubusercontent.com/ILLKX/Windows/master/README.md'
    curl() { printf 'No valid assets'; }
    [[ $(emit_windows_urls "$src") == https://download.testip.xyz/windows/old.iso ]]
    curl() { return 22; }
    [[ $(emit_windows_urls "$src") == https://download.testip.xyz/windows/old.iso ]]
    curl() { printf '<a href="https://download.testip.xyz/windows/new.iso">'; }
    [[ $(emit_windows_urls "$src") == https://download.testip.xyz/windows/new.iso ]]
    src='https://raw.githubusercontent.com/ILLKX/Windows-VirtIO/master/README.md'
    curl() { return 22; }
    [[ $(emit_windows_urls "$src") == https://download.testip.xyz/windows-virtio/other.iso ]]
    curl() { printf '%s\n' https://download.testip.xyz/Windows-VirtIO/Case.ISO.iso https://download.testip.xyz/windows-virtio/Case.ISO.iso https://download.testip.xyz/windows/wrong.iso; }
    [[ $(emit_windows_urls "$src") == https://download.testip.xyz/windows-virtio/Case.ISO.iso ]]
)
