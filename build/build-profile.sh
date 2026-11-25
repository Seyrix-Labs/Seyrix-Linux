#!/usr/bin/env bash
# Shared development/release authentication policy for ISO builders.

seyrix_build_profile_error() {
	printf 'Seyrix build profile: %s\n' "$*" >&2
}

seyrix_build_profile_load_release_policy() {
	local policy="${SEYRIX_RELEASE_POLICY_FILE:-}" key value
	local profile='' root_hash='' credentials='' bypasses=''
	local profile_seen=0 root_hash_seen=0 credentials_seen=0 bypasses_seen=0
	if [[ -z "$policy" || -L "$policy" || ! -f "$policy" || ! -O "$policy" ||
			"$(stat -c '%h' -- "$policy" 2>/dev/null)" != 1 ||
			$(( 8#$(stat -c '%a' -- "$policy" 2>/dev/null) & 077 )) -ne 0 ]]; then
		seyrix_build_profile_error 'release requires a private, caller-owned SEYRIX_RELEASE_POLICY_FILE.'
		return 2
	fi
	while IFS='=' read -r key value || [[ -n "$key$value" ]]; do
		[[ -z "$key" || "$key" == \#* ]] && continue
		case "$key" in
			profile) (( profile_seen == 0 )) || return 2; profile_seen=1; profile="$value" ;;
			root_shadow_hash) (( root_hash_seen == 0 )) || return 2; root_hash_seen=1; root_hash="$value" ;;
			development_credentials) (( credentials_seen == 0 )) || return 2; credentials_seen=1; credentials="$value" ;;
			authentication_bypasses) (( bypasses_seen == 0 )) || return 2; bypasses_seen=1; bypasses="$value" ;;
			*) seyrix_build_profile_error "unknown release policy key: $key"; return 2 ;;
		esac
	done < "$policy"
	if [[ "$profile" != release || "$credentials" != none || "$bypasses" != none ||
			! "$root_hash" =~ ^\$[0-9A-Za-z]+\$[A-Za-z0-9./$]+$ ]]; then
		seyrix_build_profile_error 'release policy must provide a crypt root hash and set development_credentials=none and authentication_bypasses=none.'
		return 2
	fi
	SEYRIX_RELEASE_ROOT_SHADOW_HASH="$root_hash"
}

seyrix_build_profile_validate() {
	local shadow="$1/config/archiso/airootfs/etc/shadow"
	SEYRIX_BUILD_PROFILE="${SEYRIX_BUILD_PROFILE:-development}"
	case "$SEYRIX_BUILD_PROFILE" in
		development)
			if ! awk -F: '$1 == "root" { n++; if ($2 != "") bad=1 }
				END { exit n == 1 && !bad ? 0 : 1 }' "$shadow"; then
				seyrix_build_profile_error 'development profile no longer matches the documented passwordless root-console configuration.'
				return 2
			fi
			;;
		release) seyrix_build_profile_load_release_policy || return $? ;;
		*) seyrix_build_profile_error 'SEYRIX_BUILD_PROFILE must be development or release.'; return 2 ;;
	esac
	export SEYRIX_BUILD_PROFILE
}

seyrix_build_profile_apply() {
	local profile_dir="$1" shadow temporary
	[[ "$SEYRIX_BUILD_PROFILE" == release ]] || return 0
	seyrix_build_profile_load_release_policy || return $?
	shadow="$profile_dir/airootfs/etc/shadow"
	[[ -f "$shadow" && ! -L "$shadow" ]] || {
		seyrix_build_profile_error 'staged release shadow file is missing or linked.'
		return 2
	}
	temporary="$(mktemp "${shadow}.XXXXXX")" || return 2
	if ! awk -F: -v hash="$SEYRIX_RELEASE_ROOT_SHADOW_HASH" \
		'BEGIN { OFS=":" } $1 == "root" { n++; $2=hash } { print }
		END { if (n != 1) exit 1 }' "$shadow" > "$temporary"; then
		rm -f -- "$temporary"
		seyrix_build_profile_error 'staged release shadow file must contain exactly one root entry.'
		return 2
	fi
	chmod --reference="$shadow" "$temporary"
	mv -f -- "$temporary" "$shadow"
	if [[ -f "$profile_dir/airootfs/etc/motd" ]]; then
		cat > "$profile_dir/airootfs/etc/motd" <<'MOTD'
Seyrix Linux
Arch Linux, x86_64

This release image does not enable passwordless root-console login.
MOTD
	fi
}
