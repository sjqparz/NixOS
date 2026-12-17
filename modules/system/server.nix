# Headless server baseline — starting point for Proxmox/KVM VMs.
# Pulls in common.nix and adds SSH, virtio drivers, QEMU guest agent and a
# serial console. Networking comes from common.nix (NetworkManager
# auto-DHCPs any NIC, so a VM needs zero per-host network config).
#
# Recipe for a new VM, e.g. "media":
#   1. flake.nix:      media = mkHost "media";
#   2. hosts/media/default.nix with:
#        imports = [ ./hardware.nix ../../modules/system/server.nix ];
#   3. after installing, copy the generated hardware-configuration.nix to
#      hosts/media/hardware.nix — it overrides the boot defaults below.
{ pkgs, lib, modulesPath, ... }:
{
  imports = [
    ./common.nix
    # nixpkgs' own profile: puts the virtio disk/NIC/SCSI drivers into the
    # initrd so the VM boots virtio hardware even before hardware.nix exists.
    (modulesPath + "/profiles/qemu-guest.nix")
  ];

  environment.systemPackages = with pkgs; [
    cifs-utils   # mount the home-lab SMB shares (//42.0.69.27/...)
    jq           # JSON wrangling for scripts and API calls
    tmux         # survive ssh disconnects
  ];

  # ---------- Boot: Proxmox defaults (SeaBIOS + virtio disk) ----------
  # lib.mkDefault = a WEAK value: a host config or generated hardware.nix
  # can override it later without Nix complaining about a conflict.
  # Proxmox's default virtio disk bus appears as /dev/vda; with a
  # virtio-scsi controller it would be /dev/sda instead.
  boot.loader.grub = {
    enable = lib.mkDefault true;
    device = lib.mkDefault "/dev/vda";
  };

  # A SeaBIOS VM has no EFI variables to talk to. OVMF/EFI VMs flip this
  # true (and swap grub for systemd-boot) in their own host config:
  #   boot.loader.grub.enable = false;
  #   boot.loader.systemd-boot.enable = true;
  #   boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault false;

  # ---------- Proxmox integration ----------
  # qemu-guest-agent: makes `qm shutdown/reboot/suspend` work from the
  # hypervisor and shows the VM's IP in the Proxmox GUI. The VM itself
  # also needs `--agent enabled=1` set with qm.
  services.qemuGuest.enable = true;

  # Boot logs + login prompt on both the normal screen and the serial
  # port — the serial one is what the Proxmox console (qm terminal) shows.
  boot.kernelParams = [ "console=tty1" "console=ttyS0,115200n8" ];

  # systemd's getty is a template service: serial-getty@ttyS0 means
  # "login prompt on the serial port ttyS0". On by default for VMs.
  systemd.services."serial-getty@ttyS0".enable = true;

  # Unattended box: if a boot step fails, keep going (SSH may still come
  # up) instead of halting in an emergency shell nobody watches.
  systemd.enableEmergencyMode = false;

  # ---------- SSH: the primary control plane ----------
  # The firewall from common.nix opens port 22 for this automatically.
  services.openssh.enable = true;

  # Per-VM, add your key and disable password logins in the host config:
  #   users.users.${username}.openssh.authorizedKeys.keys = [ "ssh-ed25519 AAAA..." ];
  #   services.openssh.settings.PasswordAuthentication = false;

  # Reachable away from home? Add to the host config:
  #   imports = [ ../../modules/system/tailscale.nix ];
}
