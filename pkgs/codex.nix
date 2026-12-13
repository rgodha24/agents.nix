{
  lib,
  stdenv,
  version,
  src,
}:
# The codex-package tarball is upstream's full install layout: the codex binary,
# its helper binaries, and bundled rg and bwrap. Linux builds are static musl.
stdenv.mkDerivation {
  pname = "codex";
  inherit version src;

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  dontStrip = true;

  installPhase = ''
    runHook preInstall
    mkdir -p $out/libexec/codex $out/bin
    cp -R bin codex-* $out/libexec/codex/
    ln -s ../libexec/codex/bin/codex $out/bin/codex
    runHook postInstall
  '';

  meta = {
    description = "Codex, OpenAI's agentic coding CLI (alpha channel)";
    homepage = "https://github.com/openai/codex";
    license = lib.licenses.asl20;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "codex";
    platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  };
}
