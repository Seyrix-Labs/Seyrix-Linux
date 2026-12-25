#!/usr/bin/env bash
set -Eeuo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
build_root="${SEYRIX_SYSTEMD_PACKAGE_ROOT:-$repo_root/recovery-artifacts/systemd-package}"
source_commit=9bf08f85
source_sha512=85b2ccb5b1ac087a6061c1b07238fff178ead7e35c44a09d0382c1334f1cd0c55745dad1dfb373f839989087c25884bf354ffe1a267b9dafc4449df9c8d169f9
install_sha512=c7459a5adf6c5df710e03cf4efedc016245b1bd945c8b475753e211947f198ee3bb2cecaff05c3bbd9eb477a7c5df7523d69bc48473f7bcfd40ac5a9d78e1097
upstream_signing_fingerprint=A9EA9081724FFAE0484C35A1A81CEA22BC8C7E2E
source_date_epoch="${SOURCE_DATE_EPOCH:-1797459526}"
builder_user=seyrix-pkgbuild
signing_home="${SEYRIX_SYSTEMD_SIGNING_HOME:-$build_root}"
gnupg_home="$signing_home/gnupg"

if (( EUID != 0 )); then
	echo "Run this package build as root inside the disposable Arch builder guest." >&2
	exit 2
fi
for command in curl gpg makepkg pacman pacman-key patch repo-add runuser useradd sha512sum; do
	command -v "$command" >/dev/null || { echo "Required command is missing: $command" >&2; exit 2; }
done
if [[ -e "$build_root" ]]; then
	echo "Package build directory already exists: $build_root" >&2
	echo "Set SEYRIX_SYSTEMD_PACKAGE_ROOT to a new, empty path to retry." >&2
	exit 2
fi
[[ "$source_date_epoch" =~ ^[0-9]+$ ]] || { echo "SOURCE_DATE_EPOCH must be numeric." >&2; exit 2; }

install -d -m 0755 "$build_root" "$build_root/src" "$build_root/repo"
curl -fsSL "https://gitlab.archlinux.org/archlinux/packaging/packages/systemd/-/raw/${source_commit}/PKGBUILD" \
	-o "$build_root/src/PKGBUILD"
printf '%s  %s\n' "$source_sha512" "$build_root/src/PKGBUILD" | sha512sum -c -
cp "$repo_root/build/systemd-262.2-PKGBUILD.patch" "$build_root/src/"
cp "$repo_root/build/systemd-logind-vt-reopen.patch" "$build_root/src/"
(cd "$build_root/src" && patch -p1 < systemd-262.2-PKGBUILD.patch)
mapfile -t source_files < <(bash -c 'source "$1"; for item in "${source[@]}"; do [[ "$item" == git+* ]] || printf "%s\n" "${item##*/}"; done' _ "$build_root/src/PKGBUILD")
for source_file in "${source_files[@]}"; do
	[[ "$source_file" == systemd-logind-vt-reopen.patch ]] && continue
	curl -fsSL "https://gitlab.archlinux.org/archlinux/packaging/packages/systemd/-/raw/${source_commit}/${source_file}" \
		-o "$build_root/src/$source_file"
done
curl -fsSL "https://gitlab.archlinux.org/archlinux/packaging/packages/systemd/-/raw/${source_commit}/systemd.install" \
	-o "$build_root/src/systemd.install"
printf '%s  %s\n' "$install_sha512" "$build_root/src/systemd.install" | sha512sum -c -

if ! id "$builder_user" >/dev/null 2>&1; then
	useradd --system --home-dir "$build_root/home" --create-home --shell /usr/bin/nologin "$builder_user"
fi
builder_uid="$(id -u "$builder_user")"
builder_gid="$(id -g "$builder_user")"
install -d -m 0700 -o "$builder_uid" -g "$builder_gid" "$signing_home" "$gnupg_home"
if ! runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" gpg --list-secret-keys --with-colons | grep -q '^sec:'; then
	runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" gpg --batch --passphrase '' \
		--quick-generate-key 'Seyrix Phase 0.2.2 package signer' ed25519 sign 0
fi
runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" gpg --keyserver hkps://keys.openpgp.org \
	--recv-keys "$upstream_signing_fingerprint"
actual_upstream_fingerprint="$(runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" \
	gpg --with-colons --fingerprint "$upstream_signing_fingerprint" | awk -F: '$1 == "fpr" { print $10; exit }')"
[[ "$actual_upstream_fingerprint" == "$upstream_signing_fingerprint" ]] || {
	echo "The upstream source signing key fingerprint did not match the pinned PKGBUILD key." >&2
	exit 1
}
signing_fingerprint="$(runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" \
	gpg --list-secret-keys --with-colons | awk -F: '$1 == "fpr" { print $10; exit }')"
[[ "$signing_fingerprint" =~ ^[A-F0-9]{40}$ ]] || { echo "Could not determine the package signing key." >&2; exit 1; }
runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" gpg --export "$signing_fingerprint" \
	> "$build_root/systemd-recovery-signing-key.gpg"
chmod 0644 "$build_root/systemd-recovery-signing-key.gpg"

mapfile -t make_dependencies < <(bash -c 'source "$1"; printf "%s\n" "${makedepends[@]}"' _ "$build_root/src/PKGBUILD")
pacman -S --needed --noconfirm devtools "${make_dependencies[@]}"
pacman-key --add "$build_root/systemd-recovery-signing-key.gpg"
pacman-key --lsign-key "$signing_fingerprint"
chown -R "$builder_uid:$builder_gid" "$build_root/src" "$gnupg_home" "$build_root/repo"
runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" SOURCE_DATE_EPOCH="$source_date_epoch" \
	bash -c 'cd "$1" && makepkg --nodeps --noconfirm --sign --key "$2" --cleanbuild --nocheck' _ \
	"$build_root/src" "$signing_fingerprint"
runuser -u "$builder_user" -- env GNUPGHOME="$gnupg_home" bash -c \
	'cd "$1/src" && meson test -C src/build --no-rebuild test-login-tables test-login test-sd-login test-login-util test-terminal-util' _ \
	"$build_root"
systemd_package="$build_root/src/systemd-262.2-2-x86_64.pkg.tar.zst"
[[ -f "$systemd_package" && -f "${systemd_package}.sig" ]] || {
	echo "The signed systemd 262.2-2 package was not produced." >&2
	exit 1
}
cp "$systemd_package" "${systemd_package}.sig" "$build_root/repo/"
GNUPGHOME="$gnupg_home" repo-add --sign --key "$signing_fingerprint" "$build_root/repo/seyrix-systemd-recovery.db.tar.gz" \
	"$build_root/repo/systemd-262.2-2-x86_64.pkg.tar.zst"
{
	printf 'Arch packaging commit: %s\n' "$source_commit"
	printf 'Arch PKGBUILD SHA-512: %s\n' "$source_sha512"
	printf 'Upstream systemd source tag: v262.2 (signed by pinned PKGBUILD validpgpkeys)\n'
	printf 'Seyrix source patch SHA-512: %s\n' "$(sha512sum "$repo_root/build/systemd-logind-vt-reopen.patch" | awk '{print $1}')"
	printf 'Package signer fingerprint: %s\n' "$signing_fingerprint"
	printf 'SOURCE_DATE_EPOCH: %s\n' "$source_date_epoch"
	printf 'Package and repo database signatures: required\n'
	sha256sum "$build_root/repo/systemd-262.2-2-x86_64.pkg.tar.zst" \
		"$build_root/repo/systemd-262.2-2-x86_64.pkg.tar.zst.sig" \
		"$build_root/repo/seyrix-systemd-recovery.db.tar.gz" \
		"$build_root/repo/seyrix-systemd-recovery.db.tar.gz.sig"
} > "$build_root/build-metadata.txt"
cat "$build_root/build-metadata.txt"
printf 'Signed local repository: %s\n' "$build_root/repo"
