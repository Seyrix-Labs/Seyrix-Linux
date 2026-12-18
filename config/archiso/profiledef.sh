#!/usr/bin/env bash
# shellcheck disable=SC2034

iso_name="seyrix"
iso_label="SEYRIX_$(date -u --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y%m)"
iso_publisher="Seyrix Project <https://github.com/Andrew281003/Seyrix-Linux>"
iso_application="Seyrix Linux development image"
iso_version="$(date -u --date="@${SOURCE_DATE_EPOCH:-$(date +%s)}" +%Y.%m.%d)"
install_dir="seyrix"
bootmodes=('bios.syslinux'
           'uefi.grub')
pacman_conf="pacman.conf"
airootfs_image_type="erofs"
# The linker auxiliary cache records device and inode data from the build host.
airootfs_image_tool_options=('-zlzma,109' -E 'ztailpacking'
                            --exclude-path=var/cache/ldconfig/aux-cache)
bootstrap_tarball_compression=(xz -9e)
file_permissions=(
  ["/etc/shadow"]="0:0:400"
)

xorriso() {
  local modalias="${isofs_dir}/boot/syslinux/hdt/modalias.gz"
  # Archiso 92 prepends the absolute staging path to this gzip stream.
  if [[ -f "$modalias" ]] && ! gzip -t -- "$modalias" 2>/dev/null; then
    tail -n +2 -- "$modalias" > "$modalias.tmp" &&
      gzip -t -- "$modalias.tmp" &&
      mv -- "$modalias.tmp" "$modalias" || return 1
  fi
  command xorriso "$@" --set_all_file_dates "=${SOURCE_DATE_EPOCH}"
}
