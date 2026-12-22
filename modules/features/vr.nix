{ ... }: {
  flake.nixosModules.feature-vr = { pkgs, ... }: {
    boot.kernelModules = [ "uinput" ];

    environment.systemPackages = with pkgs; [
      wayvr
    ];

    services.wivrn = {
      enable = true;
      openFirewall = true;
      autoStart = true;

      # The nixpkgs build disables NVENC unless cudaSupport is enabled.
      # Build WiVRn with NVENC support so the RTX 4060 can use hardware encoding.
      package = pkgs.wivrn.override { cudaSupport = true; };

      highPriority = true;

      steam.importOXRRuntimes = true;
      steam.package = pkgs.steam;

      # Configuration volontairement non déclarative : WiVRn lit et écrit
      # ~/.config/wivrn/config.json, modifiable depuis le dashboard et conservé
      # entre les démarrages. `config.enable` ferait passer un fichier en
      # /nix/store avec -f, qui écraserait à chaque démarrage les réglages du
      # dashboard (et dupliquerait wayvr avec environment.systemPackages).
    };

    # WiVRn relies on mDNS/Avahi (port 5353/UDP) for the headset to discover
    # the PC over WiFi. The module only opens 9757, so open 5353 as well.
    networking.firewall.allowedUDPPorts = [ 5353 ];
  };
}
