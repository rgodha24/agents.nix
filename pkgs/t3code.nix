{
  lib,
  stdenv,
  version,
  src,
  autoPatchelfHook,
}:
# The T3 Code CLI and server (`t3`), from the nightly release tarball.
stdenv.mkDerivation {
  pname = "t3code";
  inherit version src;

  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  nativeBuildInputs = lib.optional stdenv.hostPlatform.isElf autoPatchelfHook;
  buildInputs = lib.optional stdenv.hostPlatform.isLinux stdenv.cc.cc.lib;
  autoPatchelfIgnoreMissingDeps = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec $out/bin
    cp -R . $out/libexec/t3code
    chmod +x $out/libexec/t3code/t3
    ln -s ../libexec/t3code/t3 $out/bin/t3
    runHook postInstall
  '';

  meta = {
    description = "T3 Code CLI and server (nightly channel)";
    homepage = "https://t3.codes";
    changelog = "https://github.com/pingdotgg/t3code/releases/tag/v${version}";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "t3";
    platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  };
}
