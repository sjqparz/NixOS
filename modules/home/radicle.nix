{ username, ... }:

{
  # ---------- User level (Home Manager) ----------
  home-manager.users.${username} = {

    # Radicle p2p git client: installs `rad` + `git-remote-rad` in the user
    # profile and generates ~/.radicle/config.json (node alias defaults to
    # the username; `rad auth` cannot rewrite that file, so the alias must
    # match — pass it explicitly during the one-time ceremony below).
    programs.radicle = {
      enable = true;
      settings.node.listen = [ ]; # outbound only, no inbound peer port opened
    };

    # User-level radicle-node (systemd user service). Upstream unit carries
    # ConditionPathExists=~/.radicle/keys/radicle{,.pub}, so it stays inert
    # until the one-time key ceremony has been done by hand:
    #   rad auth --alias sean
    #   rad clone rad:z2K8fticzSEZb5PF9YDFk2GHY3V3b   # PengVIn (GTA VI recomp)
    #   cd PengVIn && nix build .#pengvin
    services.radicle.node.enable = true;
  };
}
