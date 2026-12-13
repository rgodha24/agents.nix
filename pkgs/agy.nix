{
  lib,
  stdenv,
  version,
  src,
  makeBinaryWrapper,
  autoPatchelfHook,
}:
# Google's Antigravity CLI. The tarball is a single `antigravity` binary.
stdenv.mkDerivation {
  pname = "antigravity-cli";
  inherit version src;

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  nativeBuildInputs = [makeBinaryWrapper] ++ lib.optional stdenv.hostPlatform.isElf autoPatchelfHook;
  buildInputs = lib.optional stdenv.hostPlatform.isLinux stdenv.cc.cc.lib;

  installPhase = ''
    runHook preInstall
    install -Dm755 antigravity $out/libexec/antigravity
    makeBinaryWrapper $out/libexec/antigravity $out/bin/agy \
      --set AGY_CLI_DISABLE_AUTO_UPDATE 1
    runHook postInstall
  '';

  meta = {
    description = "Google Antigravity CLI (agy)";
    homepage = "https://antigravity.google";
    license = lib.licenses.unfree;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "agy";
    platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  };
}
