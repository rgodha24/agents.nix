{
  lib,
  stdenv,
  version,
  src,
  makeBinaryWrapper,
  autoPatchelfHook,
  unzip,
  ripgrep,
}:
stdenv.mkDerivation {
  pname = "opencode";
  inherit version src;

  sourceRoot = ".";
  dontConfigure = true;
  dontBuild = true;
  # Stripping corrupts the Bun payload appended to the binary.
  dontStrip = true;

  nativeBuildInputs =
    [makeBinaryWrapper]
    ++ lib.optional stdenv.hostPlatform.isDarwin unzip
    ++ lib.optional stdenv.hostPlatform.isElf autoPatchelfHook;

  installPhase = ''
    runHook preInstall
    install -Dm755 opencode $out/libexec/opencode
    makeBinaryWrapper $out/libexec/opencode $out/bin/opencode \
      --set OPENCODE_DISABLE_AUTOUPDATE 1 \
      --prefix PATH : ${lib.makeBinPath [ripgrep]}
    runHook postInstall
  '';

  meta = {
    description = "opencode, an open source agentic coding CLI";
    homepage = "https://opencode.ai";
    license = lib.licenses.mit;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "opencode";
    platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  };
}
