{ ... }:
{
  flake.nixosModules.feature-iriun =
    { config, pkgs, lib, ... }:
    let
      # Iriun ne distribue que des paquets précompilés (.deb) : on déballe
      # l'archive, autoPatchelf corrige l'interpréteur et les dépendances
      # dynamiques, et wrapQtAppsHook fournit l'environnement Qt.
      iriunwebcam = pkgs.stdenv.mkDerivation (finalAttrs: {
        pname = "iriunwebcam";
        version = "2.9.4";

        src = pkgs.fetchurl {
          url = "https://iriun.gitlab.io/iriunwebcam-${finalAttrs.version}.deb";
          hash = "sha256-X5SNeAKlYg/MA8otEbfOIhjdS/8dmWjK8VebmBpfs2E=";
        };

        nativeBuildInputs = with pkgs; [
          autoPatchelfHook
          dpkg
          qt6.wrapQtAppsHook
        ];

        buildInputs = with pkgs; [
          alsa-lib
          avahi
          libdrm
          stdenv.cc.cc.lib
          qt6.qtbase
        ];

        unpackPhase = "dpkg-deb -x $src .";

        installPhase = ''
          runHook preInstall

          install -Dm755 usr/local/bin/iriunwebcam $out/bin/iriunwebcam
          install -Dm644 usr/share/applications/iriunwebcam.desktop $out/share/applications/iriunwebcam.desktop
          install -Dm644 usr/share/pixmaps/iriunwebcam.png $out/share/pixmaps/iriunwebcam.png

          # Le .desktop du .deb lance /usr/local/bin/iriunwebcam (chemin
          # d'installation Debian) : pointer sur le binaire du paquet.
          substituteInPlace $out/share/applications/iriunwebcam.desktop \
            --replace-fail /usr/local/bin/iriunwebcam iriunwebcam

          runHook postInstall
        '';

        # libusbmuxd est chargé par dlopen (communication USB avec iPhone),
        # donc invisible pour autoPatchelf : l'ajouter au LD_LIBRARY_PATH.
        qtWrapperArgs = [
          "--prefix" "LD_LIBRARY_PATH" ":" (lib.makeLibraryPath [ pkgs.libusbmuxd ])
        ];

        meta = {
          description = "Use your phone's camera as a webcam";
          homepage = "https://iriun.com";
          license = lib.licenses.unfree;
          platforms = [ "x86_64-linux" ];
          mainProgram = "iriunwebcam";
        };
      });
    in
    {
      # Webcam virtuelle : v4l2loopback fournit /dev/video* dans lequel
      # l'application téléphone écrit le flux vidéo.
      boot.kernelModules = [ "v4l2loopback" ];
      boot.extraModulePackages = [ config.boot.kernelPackages.v4l2loopback ];
      boot.extraModprobeConfig = ''
        # Guillemets échappés : modprobe retire sinon les guillemets et le
        # noyau découpe card_label sur l'espace (« unknown parameter
        # 'Webcam' ignored », label réduit à « Iriun »). Iriun Webcam exige
        # le nom complet pour reconnaître son périphérique virtuel.
        options v4l2loopback exclusive_caps=1 devices=1 card_label=\"Iriun Webcam\"
      '';

      environment.systemPackages = [ iriunwebcam ];
    };
}
