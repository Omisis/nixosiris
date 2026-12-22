{ ... }:
{
  flake.nixosModules.feature-base =
    { config, pkgs, inputs, ... }:
    {
      boot.loader.systemd-boot.enable = true;
      boot.loader.efi.canTouchEfiVariables = true;
      boot.kernelPackages = pkgs.linuxPackages_zen;
      powerManagement.cpuFreqGovernor = "performance";

      # Ordonnanceur sched_ext (BPF) orienté réactivité/jeu, piloté par scx_loader.
      services.scx-loader.enable = true;
      services.scx-loader.config.default_sched = "scx_lavd";
      boot.supportedFilesystems = [ "ntfs" ];

      networking.networkmanager.enable = true;

      nix.settings = {
        experimental-features = [ "nix-command" "flakes" ];
        auto-optimise-store = true;
      };
      nix.gc = {
        automatic = true;
        dates = "weekly";
        options = "--delete-older-than 14d";
      };

      time.timeZone = "Europe/Paris";
      i18n.defaultLocale = "fr_FR.UTF-8";
      i18n.extraLocaleSettings = {
        LC_ADDRESS = "fr_FR.UTF-8";
        LC_IDENTIFICATION = "fr_FR.UTF-8";
        LC_MEASUREMENT = "fr_FR.UTF-8";
        LC_MONETARY = "fr_FR.UTF-8";
        LC_NAME = "fr_FR.UTF-8";
        LC_NUMERIC = "fr_FR.UTF-8";
        LC_PAPER = "fr_FR.UTF-8";
        LC_TELEPHONE = "fr_FR.UTF-8";
        LC_TIME = "fr_FR.UTF-8";
      };

      services.goxlr-utility.enable = true;
      services.openssh.enable = true;
      services.tailscale.enable = true;
      networking.firewall.trustedInterfaces = [ "tailscale0" ];
      services.xserver.enable = true;
      services.displayManager.sddm.enable = true;
      services.desktopManager.plasma6.enable = true;
      services.xserver.xkb = {
        layout = "fr";
        variant = "azerty";
      };
      console.keyMap = "fr";

      services.udisks2.enable = true;
      services.printing.enable = true;
      services.pulseaudio.enable = false;
      security.rtkit.enable = true;
      services.pipewire = {
        enable = true;
        alsa.enable = true;
        alsa.support32Bit = true;
        pulse.enable = true;
      };

      users.users.omisium = {
        isNormalUser = true;
        description = "omisium";
        extraGroups = [ "networkmanager" "wheel" "input" ];
        packages = with pkgs; [ kdePackages.kate ];
      };

      # OpenTabletDriver: expose udev rules + blacklist conflicting kernel
      # modules (wacom) so that osu!lazer's built-in OTD can claim the
      # Wacom CTL-480. The standalone daemon is disabled to avoid conflicting
      # with lazer's integrated driver.
      hardware.opentabletdriver = {
        enable = true;
        daemon.enable = false;
      };

      programs.firefox.enable = true;

      # LocalSend: open port 53317 (TCP/UDP) permanently in the firewall.
      networking.firewall.allowedTCPPorts = [ 53317 ];
      networking.firewall.allowedUDPPorts = [ 53317 ];

      environment.shellAliases = {
        omisium = "(cd ~/code/nix && nixos-rebuild switch --flake --sudo)";
        ns = "(cd ~/code/nix && nixos-rebuild switch --flake --sudo)";
        nb = "(cd ~/code/nix && nixos-rebuild boot --flake --sudo)";
        nt = "(cd ~/code/nix && nixos-rebuild test --flake --sudo)";
        np = "(cd ~/code/nix && git pull origin)";
        nf = "(cd ~/code/nix && nix flake update)";
        cln = "sudo nix-collect-garbage -d && sudo nix-store --optimise";
      };
      nixpkgs.config.allowUnfree = true;

      hardware.wooting.enable = true;

      environment.systemPackages = with pkgs; [
        discord
        # Signal Desktop is an Electron app; on this machine (NVIDIA + Wayland)
        # its default Wayland/Vulkan GPU path is incompatible and freezes/crashes
        # the app shortly after startup. Force the X11 (XWayland) ozone backend.
        (signal-desktop.overrideAttrs (old: {
          postInstall = (old.postInstall or "") + ''
            mv $out/bin/signal-desktop $out/bin/.signal-desktop-wrapped
            makeWrapper $out/bin/.signal-desktop-wrapped $out/bin/signal-desktop \
              --add-flags "--ozone-platform=x11"
          '';
        }))
        osu-lazer-bin
        qpwgraph
        easyeffects
        librewolf
        # Build OBS with CUDA/NVENC support so the RTX 4060's hardware
        # encoder (NVENC) is detected. cudaSupport enables autoAddDriverRunpath,
        # which puts /run/opengl-driver/lib on every ELF's RUNPATH, allowing
        # obs-nvenc-test to dlopen libnvidia-encode.so.1.
        (obs-studio.override { cudaSupport = true; })
        opencode
        vlc
        inputs.zen-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
        logitech-udev-rules
        fluxer-canary-bin
        git
        python3
        gtk4
        libadwaita
        python3Packages.pygobject3
        desktop-file-utils
        anydesk
        photocraft
        proton-vpn
        (kdePackages.wallpaper-engine-plugin.overrideAttrs (old: {
          src = pkgs.fetchFromGitHub {
            owner = "catsout";
            repo = "wallpaper-engine-kde-plugin";
            rev = "ca50d24388718964ae7e6ab25a438f79a5a74aaa";
            hash = "sha256-c73q7kC4DOAxo0uhRUEo5jRZSWO8Xax4C/qxd1DoTjc=";
            fetchSubmodules = true;
          };
          patches = [ ./patches/wallpaper-engine-nix-plugin.patch ];
          postInstall = ''
            cd $out/share/plasma/wallpapers/com.github.catsout.wallpaperEngineKde
            chmod +x ./contents/pyext.py
            patchShebangs --build ./contents/pyext.py
            substituteInPlace ./contents/ui/Pyext.qml \
               --replace-fail NIX_STORE_PACKAGE_PATH ${placeholder "out"}
            cd -
          '';
        }))
        qt6.qtwebsockets
        qt6.qtwebchannel
        qt6.qtwebengine
        qt6.qtmultimedia
        qdirstat
      ];

      # GameMode : gouverneur performance + priorité du jeu à la demande
      # (à activer par jeu avec l'option de lancement Steam `gamemoderun`).
      programs.gamemode.enable = true;

      programs.steam = {
        enable = true;

        # Outils disponibles dans l'environnement FHS de Steam, à utiliser via
        # les options de lancement, par ex. : gamemoderun mangohud %command%
        extraPackages = with pkgs; [
          gamemode
          mangohud
          gamescope
        ];

        extraCompatPackages = with pkgs; [
          proton-ge-bin
        ];
      };

      hardware.graphics = {
        enable = true;
        enable32Bit = true;
      };
      services.xserver.videoDrivers = [ "nvidia" ];
      hardware.nvidia = {
        modesetting.enable = true;
        powerManagement.enable = false;
        powerManagement.finegrained = false;
        open = true;
        nvidiaSettings = true;
        package = config.boot.kernelPackages.nvidiaPackages.latest;
      };
    };
}
