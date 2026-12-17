# Headless server baseline: common core + SSH, systemd-networkd, and the
# Proxmox/KVM guest kit (virtio, QEMU guest agent, serial console).
# Starting point for Proxmox VMs; a per-VM hosts/<name>/hardware.nix generated
# after install overrides the mkDefault boot bits below.
{ config, pkgs, lib, modulesPath, ... }:
{
  imports = [
    ./common.nix
    # initrd/kernel modules for virtio disks, NICs and SCSI
    (modulesPath + "/profiles/qemu-guest.nix")
  ];

  environment.systemPackages = with pkgs; [
    cifs-utils   # home-lab SMB shares (backups, etc.)
    jq
    tmux
  ];

  # ---------- Boot: Proxmox default (q35 + SeaBIOS + virtio disk) ----------
  # Disk is /dev/vda on a virtio-blk bus, /dev/sda on virtio-scsi.
  # For OVMF/EFI VMs override in the host config with:
  #   boot.loader.grub.enable = false;
  #   boot.loader.systemd-boot.enable = true;
  #   boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.grub = {
    enable = lib.mkDefault true;
    device = lib.mkDefault "/dev/vda";
  };
  boot.loader.efi.canTouchEfiVariables = lib.mkDefault false;

  # ---------- Proxmox integration ----------
  # QEMU guest agent: needed for `qm shutdown/reboot/suspend` and for
  # Proxmox showing the VM's IP address. Enable `--agent enabled=1` on the VM.
  services.qemuGuest.enable = true;

  # Proxmox console / `qm terminal`: login prompt on the serial port.
  boot.kernelParams = [ "console=tty1" "console=ttyS0,115200n8" ];
  systemd.services."serial-getty@ttyS0".enable = true;

  # Unattended boxes: on a boot failure keep going (SSH stays reachable)
  # instead of dropping into an emergency shell we can't see.
  systemd.enableEmergencyMode = false;

  # ---------- Network: systemd-networkd, DHCP on every interface ----------
  systemd.network.enable = true;
  systemd.network.networks."10-lan" = {
    matchConfig.Name = "!lo";
    networkConfig.DHCP = "ipv4";
    linkConfig.RequiredForOnline = "routable";
  };

  # ---------- SSH: the primary control plane ----------
  # Firewall auto-opens port 22 when openssh is enabled.
  services.openssh.enable = true;
  # Per-VM, add your key and lock down password auth:
  #   users.users.${username}.openssh.authorizedKeys.keys = [ "ssh-ed25519 ..." ];
  #   services.openssh.settings.PasswordAuthentication = false;

  # Tailscale for remote access is opt-in per host:
  #   imports = [ ../../modules/system/tailscale.nix ];
}
