# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, pkgs, sddm-slice, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  
  nix.gc = { automatic = true; dates = "weekly"; options = "--delete-older-than 14d"; };
  nix.settings.auto-optimise-store = true;
  
  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # College VPN (vpn2.iiit.ac.in). The OpenVPN plugin lets NetworkManager
  # import linux.ovpn, so the VPN can be toggled like any other connection.
  networking.networkmanager.plugins = [ pkgs.networkmanager-openvpn ];
  # systemd-resolved gives split DNS: only *.iiit.ac.in lookups go to the
  # campus DNS servers while the VPN is up; everything else uses the normal DNS.
  services.resolved.enable = true;
  networking.networkmanager.dns = "systemd-resolved";

  # Set your time zone.
  time.timeZone = "Asia/Kolkata";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_IN.UTF-8";

  # glibc names this locale "en_IN/UTF-8" (plain en_IN is already UTF-8), so
  # build that one explicitly. The ".UTF-8" in LANG is what tells tmux and
  # Claude Code that Unicode works.
  i18n.supportedLocales = [ "C.UTF-8/UTF-8" "en_US.UTF-8/UTF-8" "en_IN/UTF-8" ];

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_IN.UTF-8";
    LC_IDENTIFICATION = "en_IN.UTF-8";
    LC_MEASUREMENT = "en_IN.UTF-8";
    LC_MONETARY = "en_IN.UTF-8";
    LC_NAME = "en_IN.UTF-8";
    LC_NUMERIC = "en_IN.UTF-8";
    LC_PAPER = "en_IN.UTF-8";
    LC_TELEPHONE = "en_IN.UTF-8";
    LC_TIME = "en_IN.UTF-8";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."aditya" = {
    isNormalUser = true;
    description = "Aditya";
    extraGroups = [ "networkmanager" "wheel" ];
    packages = with pkgs; [];
    shell = pkgs.zsh;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
 environment.systemPackages = with pkgs; [
   vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
   wget
   git
   alacritty
   fuzzel
   brave
   neovim
   claude-code
   tmux
   playerctl # used by niri's default XF86AudioPlay/Next/Prev binds
   vscode-fhs
   ghostty
   tealdeer
   xclip
   bat
   nautilus # file manager, opened with Mod+E in niri
   obsidian
   zoxide
   yazi
   sioyek
   zip
   unzip
   spotify
   heroic
   qbittorrent
   xwayland-satellite
   google-chrome
   kdePackages.okular
   fastfetch   
   drawio
   mousepad
   gh
   # Slice SDDM theme (flake input), installed where SDDM looks for themes.
   (stdenvNoCC.mkDerivation {
     pname = "sddm-slice";
     version = "1.5.1";
     src = sddm-slice;
     installPhase = ''
       mkdir -p $out/share/sddm/themes/sddm-slice
       cp -r . $out/share/sddm/themes/sddm-slice
       # Upstream metadata lacks QtVersion, so SDDM treats it as a Qt5 theme
       # and looks for `sddm-greeter`, which the Qt6 SDDM build doesn't ship.
       grep -q '^QtVersion=' $out/share/sddm/themes/sddm-slice/metadata.desktop \
         || echo 'QtVersion=6' >> $out/share/sddm/themes/sddm-slice/metadata.desktop
     '';
   })
];
environment.sessionVariables.DISABLE_AUTOUPDATER = "1";
  # ---------------------------------------------------------------- desktop
  # niri (scrollable-tiling Wayland compositor) + Noctalia (shell/bar).
  # The niri module also sets up xdg portals and gnome-keyring, which
  # Noctalia uses as its Secret Service provider.
  programs.niri.enable = true;

  programs.ssh.extraConfig = ''
    AddKeysToAgent yes
  '';
  programs.git.enable = true;

  # zsh as login shell (also adds it to /etc/shells and sets up completion)
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestions.enable = true;
    syntaxHighlighting.enable = true;
  };

  # Noctalia v5. The module comes from the noctalia flake input, imported in
  # flake.nix as noctalia.nixosModules.default.
  programs.noctalia = {
    enable = true;

    # Run the shell as a systemd user service bound to graphical-session.target
    # so it starts with the niri session and restarts on failure. This is the
    # alternative to a spawn-at-startup "noctalia" line in niri's config.kdl.
    systemd.enable = true;

    # NetworkManager, bluetooth, UPower and power-profiles-daemon: the
    # services Noctalia's bar and control-center widgets talk to.
    recommendedServices.enable = true;
  };

  # Fingerprint reader (Goodix 27c6:659a, supported by stock libfprint).
  # Noctalia's lock screen talks to fprintd directly (Settings > Lock screen >
  # Fingerprint Unlock), so it doesn't need pam_fprintd.
  services.fprintd.enable = true;
  # fprintd turns on fingerprint auth for every PAM service by default. Noctalia
  # checks passwords through "login", where pam_fprintd would make the password
  # box wait for a finger first, so keep "login" password-only. sudo, polkit,
  # etc. still accept a fingerprint.
  security.pam.services.login.fprintAuth = false;

  # Log in through SDDM, with its greeter on Wayland (no X server needed). Don't
  # enable autologin: typing the password here is what unlocks the keyring.
  # SDDM's PAM service goes through "login", where gnome-keyring adds its unlock
  # hook and fingerprint auth is off (above), so the password always reaches it.
  # The login password and the "login" keyring password must match.
  services.displayManager = {
    sddm = {
      enable = true;
      wayland.enable = true;
      # Slice is a Qt6 theme; its QML imports need Qt5Compat graphical
      # effects and the virtual keyboard module in the greeter.
      theme = "sddm-slice";
      extraPackages = with pkgs.kdePackages; [ qt5compat qtvirtualkeyboard ];
    };
    defaultSession = "niri";
  };
  services.gnome.gnome-keyring.enable = true;

  # Noctalia ships only its own icon glyph font; text rendering falls back to
  # fontconfig, which had nothing but DejaVu on this system.
  fonts.packages = with pkgs; [
    inter
    roboto # default font of the Slice SDDM theme
    noto-fonts
    noto-fonts-color-emoji
    nerd-fonts.jetbrains-mono
  ];

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];

    # Upstream's prebuilt Noctalia, so `nixos-rebuild` fetches the shell
    # instead of compiling it locally.
    extra-substituters = [ "https://noctalia.cachix.org" ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
    ];
  };

hardware.graphics = {
  enable = true;
  enable32Bit = true;
};

# Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

}
