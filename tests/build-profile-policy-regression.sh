#!/usr/bin/env bash
set -Eeuo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
source "$repo_root/build/build-profile.sh"
fixture="$(mktemp -d)"
trap 'rm -rf -- "$fixture"' EXIT

mkdir -p "$fixture/config/archiso/airootfs/etc" "$fixture/profile/airootfs/etc"
cp "$repo_root/config/archiso/airootfs/etc/shadow" \
	"$fixture/config/archiso/airootfs/etc/shadow"
printf 'Seyrix development image\nLog in as root without a password\n' \
	> "$fixture/config/archiso/airootfs/etc/motd"
cp "$fixture/config/archiso/airootfs/etc/shadow" \
	"$fixture/profile/airootfs/etc/shadow"
cp "$fixture/config/archiso/airootfs/etc/motd" \
	"$fixture/profile/airootfs/etc/motd"

SEYRIX_BUILD_PROFILE=development
seyrix_build_profile_validate "$fixture"
seyrix_build_profile_apply "$fixture/profile"
grep -q '^root::' "$fixture/profile/airootfs/etc/shadow"
grep -q 'without a password' "$fixture/profile/airootfs/etc/motd"

expect_release_rejected() {
	local label="$1" policy_file="${2:-}"
	if SEYRIX_BUILD_PROFILE=release SEYRIX_RELEASE_POLICY_FILE="$policy_file" \
		bash -c 'source "$1"; seyrix_build_profile_validate "$2"' \
			_ "$repo_root/build/build-profile.sh" "$fixture"; then
		printf 'FAIL: accepted %s release policy\n' "$label" >&2
		exit 1
	fi
}

expect_release_rejected missing
policy="$fixture/release-policy.conf"
write_policy() {
	printf 'profile=release\nroot_shadow_hash=%s\ndevelopment_credentials=%s\nauthentication_bypasses=%s\n' \
		"$1" "$2" "$3" > "$policy"
	chmod 600 "$policy"
}

write_policy '' none none
expect_release_rejected empty-root-hash "$policy"
write_policy '$6$salt$somecryptvalue' present none
expect_release_rejected development-credentials "$policy"
write_policy '$6$salt$somecryptvalue' none passwordless-console
expect_release_rejected authentication-bypass "$policy"
write_policy '$6$salt$somecryptvalue' none none
write_policy '!' none none
expect_release_rejected invalid-root-hash "$policy"
write_policy '$6$salt$somecryptvalue' none none
cat >> "$policy" <<'DUPLICATE'
profile=release
DUPLICATE
expect_release_rejected duplicate-policy-key "$policy"
write_policy '$6$salt$somecryptvalue' none none
chmod 644 "$policy"
expect_release_rejected non-private-policy "$policy"
chmod 600 "$policy"
ln -s "$policy" "$fixture/linked-release-policy.conf"
expect_release_rejected linked-policy "$fixture/linked-release-policy.conf"
for builder in build-iso.sh build-phase2a-iso.sh build-phase2b-iso.sh \
		build-phase2c-iso.sh build-phase2d2-iso.sh build-phase2d3b-iso.sh; do
	if SEYRIX_BUILD_PROFILE=release SEYRIX_BUILD_ROOT="$fixture/$builder" \
		bash "$repo_root/build/$builder" > "$fixture/$builder.log" 2>&1; then
		printf 'FAIL: %s generated with no release policy\n' "$builder" >&2
		exit 1
	fi
	[[ ! -e "$fixture/$builder" ]] || {
		printf 'FAIL: %s created an artifact root before policy validation\n' "$builder" >&2
		exit 1
	}
done
write_policy '$6$salt$somecryptvalue' none none
SEYRIX_BUILD_PROFILE=release SEYRIX_RELEASE_POLICY_FILE="$policy"
seyrix_build_profile_validate "$fixture"
seyrix_build_profile_apply "$fixture/profile"
grep -Fqx 'root:$6$salt$somecryptvalue:14871::::::' \
	"$fixture/profile/airootfs/etc/shadow"
! grep -q 'without a password' "$fixture/profile/airootfs/etc/motd"
printf 'PASS: development profile preserved; release policy gates and applies credentials\n'
