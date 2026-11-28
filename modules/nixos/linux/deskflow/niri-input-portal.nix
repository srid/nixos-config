# xdg-desktop-portal InputCapture backend for niri, used by Deskflow.
{ lib, rustPlatform, fetchFromGitHub, pkg-config, libxkbcommon }:

rustPlatform.buildRustPackage rec {
  pname = "niri-input-portal";
  version = "0.1.0";

  src = fetchFromGitHub {
    owner = "Qingswe";
    repo = "niri-input-portal";
    rev = "49f82a63ca53b0137ad4eea08f4cd9d72642a22b";
    hash = "sha256-qk4A9KNU+b4U5lr9Pl4oVSasMDpw0BCwdV4b5vS1U5k=";
  };

  cargoHash = "sha256-UD9jSOyY+p7JbgvfzI1zcRisITFvjGoKWscvqzylldg=";

  nativeBuildInputs = [ pkg-config ];
  buildInputs = [ libxkbcommon ];

  postInstall = ''
    install -Dm644 data/niri-input.portal \
      $out/share/xdg-desktop-portal/portals/niri-input.portal
    mkdir -p $out/share/dbus-1/services
    substitute data/org.freedesktop.impl.portal.desktop.niri-input.service \
      $out/share/dbus-1/services/org.freedesktop.impl.portal.desktop.niri-input.service \
      --replace-fail "/usr/lib/niri-input-portal" "$out/bin/niri-input-portal"
  '';

  meta = {
    description = "InputCapture portal backend for the niri compositor";
    homepage = "https://github.com/Qingswe/niri-input-portal";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
