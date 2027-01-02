# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, pkgs, ... }:

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
    ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.configurationLimit = 10;
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];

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
  
  # Luciole stuff
  programs.luciole.enable = true;
  services.gvfs.enable = true;
  services.tailscale.enable = true;
  services.cloudflare-warp = {
    enable = true;
    package = pkgs.cloudflare-warp.overrideAttrs (old: {
      # Cloudflare rotates its APT pool. The versioned endpoint still serves
      # the original package, verified against the hash pinned by Nixpkgs.
      src = pkgs.fetchurl {
        url = "https://downloads.cloudflareclient.com/v1/download/noble-intel/version/${old.version}";
        name = "cloudflare-warp_${old.version}_amd64.deb";
        hash = old.src.outputHash;
      };
    });
  };
  # Allow DDC/CI brightness control for external monitors.
  hardware.i2c.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."aditya" = {
    isNormalUser = true;
    description = "Aditya";
    extraGroups = [ "networkmanager" "wheel" "i2c" ];
    packages = with pkgs; [];
    shell = pkgs.zsh;
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;


  fileSystems."/mnt/shared" = {
    device = "/dev/disk/by-uuid/B2E40106E400CE93";
    fsType = "ntfs3";
    options = [ "uid=1000" "gid=100" "umask=022" "nofail" ];
  };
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
   tmux
   playerctl # used by niri's default XF86AudioPlay/Next/Prev binds
   ddcutil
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
   unrar
   imv # image viewer (Wayland), default for photos
   mpv # media player, default for videos
   duf
   steam
   yazi
   scanmem
   imhex
   wl-clipboard
   blender 
   uv
   parted
   tailscale
   rpi-imager
   pixi
   btop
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

  # Run generic (non-Nix) dynamically-linked ELF binaries, e.g. the
  # conda-forge python/pytorch that `pixi` installs. Without this,
  # /lib64/ld-linux-x86-64.so.2 is only NixOS's stub loader.
  programs.nix-ld.enable = true;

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

  # Log in through the Noctalia Greeter, a greetd greeter on Wayland that
  # matches the Noctalia shell look. The module (noctalia-greeter.nixosModules
  # .default in flake.nix) auto-enables greetd and points its default session at
  # noctalia-greeter-session. Don't enable autologin: typing the password here
  # is what unlocks the gnome-keyring (Noctalia's Secret Service provider).
  services.displayManager = {
    noctalia-greeter = {
      enable = true;
      # greeter.toml, rendered declaratively into the Nix store and relinked on
      # every activation. See examples/greeter.toml in the noctalia-greeter repo
      # for the full schema (appearance.scheme, palette, wallpaper, clock, ...).
      settings = {
        session.default = "niri";
        # Built-in scheme. Set to "Synced" to mirror the running Noctalia shell's
        # palette/wallpaper (that path needs a sync; see passwordless-sync-users).
        appearance.scheme = "Noctalia";
        keyboard.layout = "us";
      };
    };
    defaultSession = "niri";
  };

  # greetd runs its own PAM service. Mirror the old SDDM behaviour: keep the
  # greeter password-only (so the typed password reaches gnome-keyring rather
  # than fingerprint short-circuiting it) and let pam_gnome_keyring unlock the
  # keyring at login.
  security.pam.services.greetd = {
    fprintAuth = false;
    enableGnomeKeyring = true;
  };
  services.gnome.gnome-keyring.enable = true;

  # Default apps: imv for photos, mpv for videos, mousepad for text/config
  # files. This writes the XDG mimeapps.list associations; the packages
  # themselves are in environment.systemPackages above (imv ships imv.desktop,
  # mpv ships mpv.desktop, mousepad ships org.xfce.mousepad.desktop).
  xdg.mime.defaultApplications =
    let
      images = [
        "image/jpeg" "image/png" "image/gif" "image/webp" "image/bmp"
        "image/tiff" "image/svg+xml" "image/avif" "image/heic" "image/heif"
      ];
      videos = [
        "video/mp4" "video/x-matroska" "video/webm" "video/quicktime"
        "video/x-msvideo" "video/mpeg" "video/x-flv" "video/3gpp"
        "video/ogg" "video/x-m4v" "video/x-ms-wmv"
      ];
      texts = [
        "text/plain" "application/json" "application/yaml" "text/yaml"
        "application/x-yaml" "application/xml" "text/xml" "text/markdown"
        "text/csv" "application/toml" "text/x-log" "text/x-python"
        "application/x-shellscript" "text/x-shellscript" "application/javascript"
        "text/css"
      ];
    in
    builtins.listToAttrs (
      map (t: { name = t; value = "imv.desktop"; }) images
      ++ map (t: { name = t; value = "mpv.desktop"; }) videos
      ++ map (t: { name = t; value = "org.xfce.mousepad.desktop"; }) texts
    );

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

  # Cap battery charge at 85% to slow Li-ion calendar aging. This laptop lives
  # plugged in at a desk most of the day, so without a cap the cell would sit
  # pinned at 100% (its highest voltage) for hours — the worst case for wear.
  # thinkpad_acpi exposes the thresholds in sysfs; the values are stored in the
  # embedded controller and survive reboot/suspend, so tmpfiles just re-asserts
  # them at boot. start (80) < end (85) is required or the EC rejects the write,
  # and the start line is listed first so the lower start is applied before the
  # end constraint. A small 80/85 band also avoids constant micro-charging while
  # docked, while still leaving ~85% on hand for the couple of hours off AC.
  systemd.tmpfiles.rules = [
    "w /sys/class/power_supply/BAT0/charge_control_start_threshold - - - - 80"
    "w /sys/class/power_supply/BAT0/charge_control_end_threshold - - - - 85"
  ];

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
