# Home Manager module for piotr: recreates ~/dotfiles (stow layout) + minimal package set.
# zsh plugins are native nixpkgs packages (zplug removed); .zshrc content comes from the
# repo copy with the zplug lines stripped, plus a generated plugin-sourcing block appended.
{
  config,
  pkgs,
  inputs,
  dotfiles,
  ...
}:

let
  # community flakes (no homeModules; packages.<system>.default) -
  # commented out for the install (uncomment after the install)
  roxPkg = inputs.rox.packages.${pkgs.stdenv.hostPlatform.system}.default;
  spotifastPkg = inputs.spotifast.packages.${pkgs.stdenv.hostPlatform.system}.default;
  # org.kde.kirigami QML module (quickshell PlayerPanel Slider). nixpkgs'
  # kdePackages.kirigami is only a propagated-input marker - it installs
  # no files, so the QML module never reaches the profile. Build the
  # module from source instead (mirrors nixpkgs kde-frameworks
  # kirigami2.nix; Qt 6.12 merged QuickControls2/GraphicalEffects
  # into qtbase).
  # Commented out for the install (builds from source, blocks); uncomment after.
  kirigamiQml = pkgs.stdenv.mkDerivation {
    pname = "kirigami";
    version = "6.33.0";
    src = pkgs.fetchFromGitHub {
      owner = "KDE";
      repo = "kirigami";
      tag = "v6.33.0";
      hash = "sha256-o+4War98nFx4iBDXIPpK6NyU9LNHDqWfsbJjY821x5Y=";
    };
    nativeBuildInputs = [
      pkgs.cmake
      pkgs.kdePackages.extra-cmake-modules
      pkgs.qt6.qttools
    ];
    buildInputs = [ pkgs.qt6.qtbase ];
    dontWrapQtApps = true;
  };

  # Custom Bibata cursor theme, kept compressed in the repo and unpacked
  # into the standard icon theme layout for Home Manager's pointerCursor.
  cursorTheme =
    pkgs.runCommandLocal "bibata-modern-catppuccin-frappe"
      {
        nativeBuildInputs = [ pkgs.xz ];
      }
      ''
        mkdir -p "$out/share/icons"
        tar -xJf ${./cursor/Bibata-Modern-Catppuccin-Frappe.tar.xz} -C "$out/share/icons"
      '';

  # Replaces the old `zplug load` (zplug deferred plugins + oh-my-zsh plugins).
  zshPlugins = ''
    # --- nix-native zsh plugins (replace zplug) ---
    autoload -Uz compinit && compinit
    source ${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins/git/git.plugin.zsh
    source ${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins/github/github.plugin.zsh
    source ${pkgs.fzf}/share/fzf/completion.zsh
    source ${pkgs.fzf}/share/fzf/key-bindings.zsh
    source ${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins/dirhistory/dirhistory.plugin.zsh
    source ${pkgs.oh-my-zsh}/share/oh-my-zsh/plugins/fancy-ctrl-z/fancy-ctrl-z.plugin.zsh
    source ${pkgs.zsh-autosuggestions}/share/zsh-autosuggestions/zsh-autosuggestions.zsh
    source ${pkgs.zsh-autopair}/share/zsh/zsh-autopair/autopair.zsh
    source ${pkgs.zsh-vi-mode}/share/zsh-vi-mode/zsh-vi-mode.zsh
    # classic zsh-syntax-highlighting: the catppuccin-frappe theme file sourced
    # earlier in .zshrc styles exactly this highlighter
    source ${pkgs.zsh-syntax-highlighting}/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
  '';
in
{
  # Zen Browser via the flake's Home Manager module (beta channel;
  # default and beta both install beta). Manages ~/.config/zen - the
  # ~/.config/zen_browser home.file link below stays as-is.
  # Commented out for the install (RAM-backed store too small);
  # uncomment after the install.
  imports = [ inputs.zen-browser.homeModules.beta ];
  programs.zen-browser = {
    enable = true;
    setAsDefaultBrowser = true;
  };

  home.stateVersion = "26.05";
  xdg.autostart.enable = true; # required by programs.keepassxc.autostart

  # Cursor theme for Hyprland/hyprcursor, X11 (XCURSOR_*), and GTK apps.
  home.pointerCursor = {
    enable = true;
    package = cursorTheme;
    name = "Bibata-Modern-Catppuccin-Frappe";
    size = 24;
    gtk.enable = true;
    hyprcursor.enable = true;
  };
  gtk.enable = true;

  home.packages = with pkgs; [
    # shell / cli (from pkg_install.sh, minimal set)
    zsh
    bash
    (git.override { withLibsecret = true; })
    # neovim is installed via programs.neovim below (needs the blink-pairs
    # plugin on the runtimepath; plain home.packages doesn't do that).
    starship
    zoxide
    fzf
    bat
    eza
    fd
    ripgrep
    jq
    lazygit
    tmux
    stow
    rsync
    unzip
    p7zip
    sshfs
    fastfetch
    catimg

    # zsh plugins (nix-native, sourced by .zshrc)
    oh-my-zsh # only for its plugins/*.plugin.zsh files
    zsh-autosuggestions
    zsh-syntax-highlighting
    zsh-vi-mode
    zsh-autopair

    # wayland / desktop tools referenced by the dotfile configs
    wl-clipboard
    cliphist
    brightnessctl
    playerctl
    hyprcursor
    hyprshot
    hyprpolkitagent
    gnome-keyring
    libsecret
    glib # gsettings (cursor theme in hyprland.lua)
    quickshell # qs
    kirigamiQml # org.kde.kirigami QML module - commented out for the install
    kdePackages.qqc2-desktop-style # org.kde.desktop QML module - commented out for the install
    kdePackages.sonnet # org.kde.sonnet QML module - commented out for the install
    vicinae
    ghostty
    satty
    zathura # wrapper already includes the mupdf pdf plugin (useMupdf ? true)
    luciole # file manager referenced in hyprland.lua
    kdePackages.dolphin
    awww # wallpaper daemon referenced in hyprland.lua autostart

    # Neovim LSP servers + formatters (replaces Mason downloads; Neovim
    # looks up each server's cmd on PATH). jdtls and jsonlint have no
    # nixpkgs package - skipped.
    lua-language-server # lua_ls
    basedpyright # basedpyright-langserver
    rust-analyzer # rust_analyzer
    tinymist # tinymist (typst)
    zls # zig
    clang-tools # clangd + clang-format
    bash-language-server # bashls
    vscode-css-languageserver # cssls
    vscode-html-languageserver # html
    vscode-json-languageserver # jsonls
    intelephense # intelephense (php)
    tailwindcss-language-server # tailwindcss
    typescript-language-server # ts_ls
    texlab # texlab (latex)
    qt6.qtdeclarative # qmlls - commented out for the install
    omnisharp-roslyn # omnisharp (bin is "OmniSharp" - wrapper below) - commented out for the install (builds from source)
    emmet-language-server # emmet-ls (bin name mismatch - wrapper below)
    nixd

    # formatters/linters from the old mason ensure_installed list
    black # python
    pylint
    shellcheck
    stylua # lua
    prettier # js/html/css/json
    htmlhint
    typst # typst-preview plugin
    rustfmt # rust
    beautysh # bash
    asmfmt # assembly
    prettypst # typst
    tex-fmt # latex
    eslint_d
    nixfmt
    # bin-name wrappers (Neovim's cmd differs from the nixpkgs binary name)
    (pkgs.writeShellScriptBin "omnisharp" "exec ${omnisharp-roslyn}/bin/OmniSharp \"$@\"") # commented out for the install
    (pkgs.writeShellScriptBin "emmet-ls" "exec ${emmet-language-server}/bin/emmet-language-server \"$@\"")

    # zen-browser command (hyprland.lua spawns it) -> the HM module's
    # zen-beta binary - commented out for the install
    (pkgs.writeShellScriptBin "zen-browser" "exec zen-beta \"$@\"")
    # media / audio / desktop tools - commented out for the install
    # (RAM-backed store too small; uncomment after the install)
    easyeffects # audio effects (PipeWire)
    blender
    pavucontrol # PulseAudio Volume Control (GTK mixer)

    pdfcraft
    wordcraft
    gridcraft
    photocraft
    keepassxc

    opencode

    qbittorrent
    mpv
    heroic # Heroic Games Launcher
    btop
    solaar # Logitech receiver GUI
    equibop # Discord client (preferred over discord)
    feh # image viewer
    wine # wine64
    winetricks
    # GE-Proton is added via programs.steam.extraCompatPackages in
    # hosts/laptop/configuration.nix (proton-ge-bin cannot be in home.packages).
    zapfast # native WhatsApp client
    roxPkg # native music player (Foobar2000 successor) - commented out for the install
    spotifastPkg # native Spotify client - commented out for the install

    # icons
    papirus-icon-theme
  ];

  # Neovim via programs.neovim: the wrapper puts Nix-built plugins on the
  # runtimepath. blink.pairs is Rust-backed (compiled libblink_pairs.so);
  # vim.pack only fetches the Lua sources, so it must not manage it.
  programs.neovim = {
    enable = true;
    # Load the runtimepath setup via the wrapper --cmd, not a
    # ~/.config/nvim/init.lua file: that would conflict with the
    # whole-directory mkOutOfStoreSymlink for .config/nvim.
    sideloadInitLua = true;
    plugins = [
      pkgs.vimPlugins.blink-pairs
      pkgs.vimPlugins.blink-cmp
    ];
  };

  programs.keepassxc = {
    enable = true;
    autostart = false;
    settings = {
      Browser.Enabled = true;
    };
  };

  # Set Dolphin as the default file manager
  xdg.mimeApps = {
    enable = true;
    defaultApplications = {
      "inode/directory" = [ "org.kde.dolphin.desktop" ];
    };
  };

  # Route the file picker to KDE's portal
  xdg.portal = {
    enable = true;
    extraPortals = [ pkgs.kdePackages.xdg-desktop-portal-kde ];
    config.common = {
      default = [ "hyprland" ];
      "org.freedesktop.impl.portal.FileChooser" = [ "kde" ];
    };
  };

  # Force GTK apps to use the XDG file picker
  home.sessionVariables = {
    GTK_USE_PORTAL = "1";
  };

  # All dotfiles, stow-package "." layout, minus .stow-local-ignore entries.
  home.file = {
    ".zshrc".text = (builtins.readFile "${dotfiles}/.zshrc") + "\n" + zshPlugins;
    ".zsh".source = "${dotfiles}/.zsh";
    ".ideavimrc".source = "${dotfiles}/.ideavimrc";
    ".config/bat/config".source = "${dotfiles}/.config/bat/config";
    ".config/btop/btop.conf".source = "${dotfiles}/.config/btop/btop.conf";
    ".config/dunst/dunstrc".source = "${dotfiles}/.config/dunst/dunstrc";
    ".config/environment_d/firefox.conf".source = "${dotfiles}/.config/environment_d/firefox.conf";
    ".config/fastfetch".source = "${dotfiles}/.config/fastfetch";
    ".config/foot/foot.ini".source = "${dotfiles}/.config/foot/foot.ini";
    ".config/ghostty/config".source = "${dotfiles}/.config/ghostty/config";
    ".config/git/config".source = "${dotfiles}/.config/git/config";
    ".config/hypr".source = "${dotfiles}/.config/hypr";
    ".config/kded6rc".source = "${dotfiles}/.config/kded6rc";
    ".config/kitty".source = "${dotfiles}/.config/kitty";
    ".config/lazygit/config.yml".source = "${dotfiles}/.config/lazygit/config.yml";
    ".config/mpv/mpv.conf".source = "${dotfiles}/.config/mpv/mpv.conf";
    ".config/niri/config.kdl".source = "${dotfiles}/.config/niri/config.kdl";
    # Writable (not store): vim.pack writes nvim-pack-lock.json here.
    ".config/nvim".source =
      config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/nixos-config/dotfiles/.config/nvim";
    ".config/quickshell".source = "${dotfiles}/.config/quickshell";
    ".config/satty/config.toml".source = "${dotfiles}/.config/satty/config.toml";
    ".config/starship.toml".source = "${dotfiles}/.config/starship.toml";
    ".config/vicinae/settings.json".source = "${dotfiles}/.config/vicinae/settings.json";
    ".config/wezterm/wezterm.lua".source = "${dotfiles}/.config/wezterm/wezterm.lua";
    ".config/xdg-desktop-portal/hyprland-portals.conf".source =
      "${dotfiles}/.config/xdg-desktop-portal/hyprland-portals.conf";
    ".config/yazi".source = "${dotfiles}/.config/yazi";
    ".config/zathura".source = "${dotfiles}/.config/zathura";
    ".config/zen_browser".source = "${dotfiles}/.config/zen_browser";
  };

  # KDE color schemes (qt6ct-kde picks them up from ~/.local/share/color-schemes)
  xdg.dataFile."color-schemes/CatppuccinFrappePeach.colors".source =
    ./color-schemes/CatppuccinFrappePeach.colors;
  xdg.dataFile."color-schemes/CatppuccinMochaPeach.colors".source =
    ./color-schemes/CatppuccinMochaPeach.colors;
}
