{
  lib,
  stdenv,
  version,
  src,
}:
# herdr ships one binary per platform; the Linux ones are static-pie, so they
# need no patching.
stdenv.mkDerivation {
  pname = "herdr";
  inherit version src;

  dontUnpack = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/herdr
    runHook postInstall
  '';

  meta = {
    description = "herdr, a terminal workspace manager for coding agents";
    homepage = "https://github.com/herdrdev/herdr";
    license = lib.licenses.asl20;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "herdr";
    platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  };
}
