# Full NixOS config for the laptop (hostname "laptop").
# Hyprland (UWSM) + SDDM + Home Manager dotfiles, NixOS unstable.
# Disk layout via disko (ESP 500M + ext4 root + 16G swap on /dev/nvme0n1).
{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
{
  imports = [
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    inputs.home-manager.nixosModules.home-manager
    inputs.ilya-fedin.nixosModules.qt6ct
  ];

  # UEFI laptop: systemd-boot + EFI partition (disko provides the ESP)
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use the newest kernel available in nixpkgs (default is the older LTS)
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "laptop";
  networking.networkmanager.enable = true;

  # Disk layout (disko): ESP 500M + ext4 root + 16G swap on /dev/nvme0n1
  # (device overridden by --disk at install time)
  disko.devices = {
    disk = {
      main = {
        device = "/dev/nvme0n1";
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              type = "EF00";
              size = "500M";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };
            root = {
              end = "-16G";
              content = {
                type = "filesystem";
                format = "ext4";
                mountpoint = "/";
              };
            };
            swap = {
              size = "16G";
              content = {
                type = "swap";
              };
            };
          };
        };
      };
    };
  };


  time.timeZone = "Europe/Warsaw";

  # bootvine
  services.bootvine.enable = true;

  # SSH access (key auth) - connect from the workstation with the
  # piotr@Desktop key
  services.openssh.enable = true;

  services.udisks2.enable = true;
  services.gvfs.enable = true;

  services.power-profiles-daemon.enable = true;
  # UPower daemon: required by Quickshell (and other desktop tools) to
  # detect the battery and report charge/charging state.
  services.upower.enable = true;

  programs.zsh.enable = true;

  # Desktop: Hyprland (UWSM session) + SDDM (Wayland)
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      theme = "catppuccin-frappe-mauve";
      settings.Users = {
        RememberLastUser = true;
        RememberLastSession = true;
      };
    };
  };

  # SDDM has no DefaultUser option: the greeter pre-fills the username from
  # /var/lib/sddm/state.conf (Last.User). Seed it with piotr and the UWSM
  # session so the login screen only asks for the password.
  system.activationScripts.sddmDefaultUser = {
    deps = [ "users" ];
    text = ''
      if ! ${pkgs.gnugrep}/bin/grep -qx 'User=piotr' /var/lib/sddm/state.conf 2>/dev/null; then
          ${pkgs.coreutils}/bin/install -d -o sddm -g sddm -m 0700 /var/lib/sddm
              printf '[Last]\nUser=piotr\nSession=hyprland-uwsm.desktop\n' > /var/lib/sddm/state.conf
              ${pkgs.coreutils}/bin/chown sddm:sddm /var/lib/sddm/state.conf
              ${pkgs.coreutils}/bin/chmod 0600 /var/lib/sddm/state.conf
              fi
    '';
  };

  # SDDM theme + darkly (Qt theme) as system packages
  environment.systemPackages = [
    (pkgs.catppuccin-sddm.override { flavor = "frappe"; })
    pkgs.darkly
  ];

  # Audio: PipeWire + WirePlumber + rtkit
  services.pipewire.enable = true;
  services.pipewire.wireplumber.enable = true;
  security.rtkit.enable = true;

  # Fonts (nerd-fonts + Geist, used by ghostty/kitty/foot/zathura configs)
  fonts.packages = [
    pkgs.nerd-fonts.fira-code
    pkgs.nerd-fonts.iosevka-term
    pkgs.nerd-fonts.blex-mono
    pkgs.geist-font
    pkgs.material-symbols
    pkgs.ibm-plex
  ];

  # Nix flakes system-wide
  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];

  # Some desktop/LSP packages are unfree (e.g. intelephense)
  nixpkgs.config.allowUnfree = true;

  # libinput 1.33.0 has a touchpad tap assertion crash fixed in 1.33.1
  # (upstream libinput 1.33.1, nixpkgs PR #603775). Backport via overlay
  # until this flake's nixpkgs input is updated.
  nixpkgs.overlays = [
    (final: prev: {
      libinput = prev.libinput.overrideAttrs (old: {
        version = "1.33.1";
        src = prev.fetchFromGitLab {
          domain = "gitlab.freedesktop.org";
          owner = "libinput";
          repo = "libinput";
          tag = "1.33.1";
          hash = "sha256-LwAxnx+/nnWavsEXnmYxHkxHukm/wvupmS5enK2ShaA=";
        };
      });
    })
  ];

  # qt6ct-kde (KDE-patched qt6ct) via the NUR input
  qt.enable = true;
  qt.platformTheme = "qt5ct"; # covers qt6ct too

  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
    remotePlay.openFirewall = true; # Steam Remote Play
    dedicatedServer.openFirewall = true; # Source Dedicated Server
    localNetworkGameTransfers.openFirewall = true; # Local network transfers
  };

  # Home Manager: dotfiles (stow layout) + packages
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.extraSpecialArgs = {
    inherit inputs;
    inherit (inputs) dotfiles;
  };
  home-manager.users.piotr = import ../../home/piotr.nix;

  # quickshell lockscreen PAM service
  environment.etc."pam.d/quickshell-lock".source = ./quickshell-lock;

  users.mutableUsers = false;
  users.users.piotr = {
    isNormalUser = true;
    hashedPasswordFile = "/etc/secrets/piotr.hash";
    description = "Piotr Dabrowa";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIds5VrVx1HXIIrtrWne4wQVQPvncu5C9vffBNE2S0qg piotr@Desktop"
    ];
  };

  system.stateVersion = "26.11";
}
