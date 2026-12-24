# Full NixOS config for the laptop (hostname "laptop").
# Hyprland (UWSM) + SDDM + Home Manager dotfiles, NixOS unstable.
# Disk layout via disko (ESP 500M + ext4 root + 16G swap on /dev/nvme0n1).
{ config, lib, pkgs, inputs, ... }:
{
  imports = [
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
    inputs.home-manager.nixosModules.home-manager
  ];

  # UEFI laptop: systemd-boot + EFI partition (disko provides the ESP)
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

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

  # SSH access (key auth) - connect from the workstation with the
  # piotr@Desktop key
  services.openssh.enable = true;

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
    };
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
    pkgs.geist-font
  ];

  # Nix flakes system-wide
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Some desktop/LSP packages are unfree (e.g. intelephense)
  nixpkgs.config.allowUnfree = true;

  # qt6ct-kde (KDE-patched qt6ct) via the NUR input - commented out
  # for the install (builds from source, blocks); uncomment after.
  # imports = [ inputs.ilya-fedin.nixosModules.qt6ct ];
  # qt.enable = true;
  # qt.platformTheme = "qt5ct"; # covers qt6ct too

  # Home Manager: dotfiles (stow layout) + packages
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.extraSpecialArgs = { inherit (inputs) dotfiles; };
  home-manager.users.piotr = import ../../home/piotr.nix;

  # quickshell lockscreen PAM service
  environment.etc."pam.d/quickshell-lock".source =
    ./quickshell-lock;

  users.mutableUsers = false;
  users.users.piotr = {
    isNormalUser = true;
    hashedPassword = "$6$g7c42zQxFjugTd/1$oU0wl0ayXJQz/VwOYp/TbWOm8kKOZXXAMWMYeT4bVgFetKOsyKu6hh/EfDVy6wuhXcmowUw9oJuTLLsfBzOeM1"; # temppwd
    description = "Piotr Dabrowa";
    extraGroups = [ "networkmanager" "wheel" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIds5VrVx1HXIIrtrWne4wQVQPvncu5C9vffBNE2S0qg piotr@Desktop"
    ];
  };

  system.stateVersion = "26.11";
}
