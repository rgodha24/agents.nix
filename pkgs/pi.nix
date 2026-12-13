{
  lib,
  stdenv,
  version,
  src,
  makeBinaryWrapper,
  autoPatchelfHook,
}:
# The release tarball is a Bun-compiled `pi` binary next to the assets, themes
# and native modules it loads from its own directory, so the tree stays intact.
stdenv.mkDerivation {
  pname = "pi";
  inherit version src;

  dontConfigure = true;
  dontBuild = true;
  # Stripping corrupts the Bun payload appended to the binary.
  dontStrip = true;

  nativeBuildInputs = [makeBinaryWrapper] ++ lib.optional stdenv.hostPlatform.isElf autoPatchelfHook;
  buildInputs = lib.optional stdenv.hostPlatform.isLinux stdenv.cc.cc.lib;
  # The X11 clipboard module dlopens libX11 only when a display is present.
  autoPatchelfIgnoreMissingDeps = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    cp -R . $out/libexec/pi
    makeBinaryWrapper $out/libexec/pi/pi $out/bin/pi \
      --set PI_SKIP_VERSION_CHECK 1
    runHook postInstall
  '';

  meta = {
    description = "pi, a minimal agentic coding CLI";
    homepage = "https://github.com/badlogic/pi-mono";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "pi";
    platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  };
}
