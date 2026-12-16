#!/usr/bin/env bash
set -euo pipefail

# Match installed RPMs exactly, not globs. Leave firmware, codecs, input
# methods, boot/update tooling and the desktop session intact.
optional=(
  firefox firefox-langpacks thunderbird libreoffice-core libreoffice-writer
  libreoffice-calc libreoffice-impress libreoffice-draw libreoffice-math
  akregator kaddressbook kmail kontact korganizer
  elisa-player dragon-player kmahjongg kmines kpat ksudoku
  kate icoutils distrobox appimage-thumbnailer htop fzf tmux
  nvtop powerstat oversteer-udev openrgb-udev-rules solaar-udev
  nvidia-container-toolkit nvidia-container-toolkit-base
  libnvidia-container-tools libnvidia-container1
  brew homebrew linuxbrew
)
installed=()
for pkg in "${optional[@]}"; do
  if rpm -q --quiet "$pkg"; then installed+=("$pkg"); fi
done

# Protect platform components against dependent-package removals.
baseline=$(mktemp)
trust_pem=$(mktemp)
trap 'rm -f "$baseline" "$trust_pem"' EXIT
rpm -qa --qf '%{NAME}\n' | sort -u > "$baseline"
if (( ${#installed[@]} )); then
  dnf5 -y --setopt=clean_requirements_on_remove=False remove "${installed[@]}"
fi
while IFS= read -r pkg; do
  case "$pkg" in
    plasma-*|kwin*|kpipewire*|sddm*|kernel*|bootc|rpm-ostree*|flatpak|NetworkManager*|pipewire*|wireplumber|linux-firmware*|mesa-*|nvidia-driver*|nvidia-kmod-common|nvidia-modprobe)
      rpm -q --quiet "$pkg" || { echo "Required component was removed: $pkg" >&2; exit 1; }
      ;;
  esac
done < "$baseline"
for exe in /usr/bin/brew /usr/local/bin/brew /opt/homebrew/bin/brew /home/linuxbrew/.linuxbrew/bin/brew; do
  if [[ -e "$exe" || -L "$exe" ]]; then
    echo "Unexpected Homebrew in the base image: $exe" >&2
    exit 1
  fi
done
if command -v brew >/dev/null; then echo 'Homebrew is on PATH' >&2; exit 1; fi

# The kernel and NVIDIA modules come from one upstream image. Validate the
# kernel against the bundled public certificate and require its module signer.
cert=/etc/pki/akmods/certs/akmods-blue-build.der
openssl x509 -inform DER -in "$cert" -out "$trust_pem"
expected_signer=$(openssl x509 -in "$trust_pem" -noout -subject -nameopt multiline | sed -n 's/^[[:space:]]*commonName[[:space:]]*=[[:space:]]*//p')
test -n "$expected_signer"
shopt -s nullglob
kernels=(/usr/lib/modules/*/vmlinuz)
(( ${#kernels[@]} == 1 ))
kernel_path=${kernels[0]}
kernel=${kernel_path%/vmlinuz}
kernel=${kernel##*/}
sbverify --cert "$trust_pem" "$kernel_path"
for module in nvidia nvidia_modeset nvidia_drm nvidia_uvm nvidia_peermem; do
  signer=$(modinfo -k "$kernel" -F signer "$module")
  vermagic=$(modinfo -k "$kernel" -F vermagic "$module")
  [[ "$signer" == "$expected_signer" && "${vermagic%% *}" == "$kernel" ]] || {
    echo "$module: unexpected signer or kernel ABI ($signer / $vermagic)" >&2
    exit 1
  }
  printf 'OK: %s (%s, %s)\n' "$module" "$signer" "$kernel"
done
