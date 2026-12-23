# NixOS system config for the laptop (hostname "laptop").
# Same desktop setup as the VM (Hyprland UWSM + SDDM + Home Manager);
# disk layout via disko (ESP + ext4 root + swap on /dev/nvme0n1).
{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    inputs.home-manager.nixosModules.home-manager
    inputs.ilya-fedin.nixosModules.qt6ct
    ./hardware-configuration.nix
    inputs.disko.nixosModules.disko
  ];

  # UEFI laptop: systemd-boot + EFI partition (disko provides the ESP)
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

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
  # Mullvad VPN: daemon + GUI (services.mullvad-vpn; wiki-recommended)
  services.mullvad-vpn.enable = true;
  services.mullvad-vpn.gui.enable = true;

  time.timeZone = "Europe/Warsaw";
  i18n.defaultLocale = "en_US.UTF-8";
  i18n.extraLocaleSettings = {
    LC_ADDRESS = "pl_PL.UTF-8";
    LC_IDENTIFICATION = "pl_PL.UTF-8";
    LC_MEASUREMENT = "pl_PL.UTF-8";
    LC_MONETARY = "pl_PL.UTF-8";
    LC_NAME = "pl_PL.UTF-8";
    LC_NUMERIC = "pl_PL.UTF-8";
    LC_PAPER = "pl_PL.UTF-8";
    LC_TELEPHONE = "pl_PL.UTF-8";
    LC_TIME = "pl_PL.UTF-8";
  };
  services.xserver.xkb = {
    layout = "pl";
  };
  console.keyMap = "pl2";

  # Required so the zsh login shell gets proper PATH/env (assertion in nixos module)
  programs.zsh.enable = true;

  users.users.piotr = {
    isNormalUser = true;
    description = "Piotr Dabrowa";
    extraGroups = [ "networkmanager" "wheel" ];
    shell = pkgs.zsh;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIds5VrVx1HXIIrtrWne4wQVQPvncu5C9vffBNE2S0qg piotr@Desktop"
    ];
  };

  nixpkgs.config.allowUnfree = true;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Keep the store from growing unboundedly on the VM.
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 30d";
  };
  nix.optimise = {
    automatic = true;
    dates = [ "03:45" ];
  };

  services.openssh = {
    enable = true;
    settings = {
      PermitRootLogin = "no";
      PasswordAuthentication = false;
    };
  };

  # --- Desktop: Hyprland via UWSM + SDDM (catppuccin frappe theme) ---
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };

  services.displayManager.sddm = {
    enable = true;
    wayland.enable = true;
    theme = "catppuccin-frappe-mauve";
  };

  # Qt: qt6ct (KDE-patched via ilya-fedin NUR module); qt5ct covers qt6ct
  qt.enable = true;
  qt.platformTheme = "qt5ct";

  environment.systemPackages = [
    (pkgs.catppuccin-sddm.override { flavor = "frappe"; })
    pkgs.hyprpolkitagent
    pkgs.darkly # Qt dark style (styles/darkly6.so, registered as "darkly")
  ];

  # Darkly as the default Qt style for apps not configured via qt6ct.
  environment.sessionVariables.QT_STYLE_OVERRIDE = "darkly";

  # quickshell lockscreen auth: dotfiles/.config/quickshell/pam/quickshell-lock
  # (LockContext.qml's PamContext names /etc/pam.d/quickshell-lock)
  security.pam.services.quickshell-lock.text =
    builtins.readFile ../../dotfiles/.config/quickshell/pam/quickshell-lock;

  # Audio (wpctl etc. referenced by hyprland.lua)
  services.pipewire.enable = true;
  security.rtkit.enable = true;

  # Fonts referenced by the dotfile configs:
  # kitty -> FiraCode, foot/ghostty -> IosevkaTerm Nerd Font, zathura -> GeistMono
  fonts.packages = with pkgs; [
    nerd-fonts.fira-code
    nerd-fonts.iosevka-term
    geist-font
    material-symbols # Material Symbols Rounded - quickshell iconFamily (name-ligature icons)
    inter # hyprlock $font
  ];

  # --- Home Manager ---
  home-manager = {
    useGlobalPkgs = true;
    useUserPackages = true;
    extraSpecialArgs = { inherit inputs; };
    users.piotr = import ../../home/piotr.nix;
  };

  system.stateVersion = "26.11";
}