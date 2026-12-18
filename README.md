# Star OS

Fedora Kinoite 44 (KDE Plasma, x86-64) with the signed kernel and NVIDIA
580-series stack from [BlueBuild's Kinoite base](https://github.com/blue-build/base-images#nvidia).
No Bazzite, Homebrew, COPR additions or preinstalled Flatpak apps from this
recipe. The build removes optional desktop apps, extra utilities and the
NVIDIA container toolkit where present, preserving boot, updates, Plasma,
network, audio, Mesa, firmware and the NVIDIA desktop drivers.

## Verify before installing

- CI builds test branches and pull requests without publishing; only a
  successful default-branch build can publish the image.
- The build checks that Homebrew is absent, verifies the boot kernel signature
  against the bundled BlueBuild certificate, and checks the NVIDIA modules'
  signer and kernel ABI. This does not substitute for a Secure Boot hardware
  test or prove that a given graphics card is supported.
- The 580-series image is the default here; confirm the GPU supports it before
  switching. With Secure Boot enabled, follow
  [BlueBuild's key enrollment instructions](https://github.com/blue-build/base-images#migration-from-ublue-base-images).
  This is separate from verifying the published OCI image with Cosign and
  this repository's `cosign.pub`.
- On a test machine, verify that Secure Boot is enabled, Plasma starts, the
  NVIDIA modules load and `nvidia-smi` shows the expected GPU. Keep a working
  deployment available for rollback. Existing Homebrew files and apps under
  your home directory are not deleted by the image.
