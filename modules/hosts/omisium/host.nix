{ self, inputs, ... }: {
  flake.nixosConfigurations.omisium = inputs.nixpkgs.lib.nixosSystem {
    specialArgs = { inherit inputs; };
    modules = [
      {
        networking.hostName = "omisium";
        networking.interfaces.enp3s0.wakeOnLan = {
          enable = true;
          policy = [ "magic" ];
        };
        system.stateVersion = "26.05";
      }
      self.nixosModules.host-omisium-hardware
      self.nixosModules.feature-base
      self.nixosModules.feature-iriun
      self.nixosModules.feature-vr
    ];
  };
}
