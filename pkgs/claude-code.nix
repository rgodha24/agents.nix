{
  lib,
  stdenv,
  version,
  src,
  makeBinaryWrapper,
  autoPatchelfHook,
  procps,
  ripgrep,
  bubblewrap,
  socat,
}:
stdenv.mkDerivation {
  pname = "claude-code";
  inherit version src;

  dontUnpack = true;
  # Stripping corrupts the Bun payload appended to the binary.
  dontStrip = true;

  nativeBuildInputs = [makeBinaryWrapper] ++ lib.optional stdenv.hostPlatform.isElf autoPatchelfHook;

  # `.claude-unwrapped` is the name dotfiles scripts look for when reading the binary.
  installPhase = ''
    runHook preInstall
    install -Dm755 $src $out/bin/.claude-unwrapped
    makeBinaryWrapper $out/bin/.claude-unwrapped $out/bin/claude \
      --inherit-argv0 \
      --set DISABLE_AUTOUPDATER 1 \
      --set DISABLE_INSTALLATION_CHECKS 1 \
      --set USE_BUILTIN_RIPGREP 0 \
      --prefix PATH : ${lib.makeBinPath ([procps ripgrep] ++ lib.optionals stdenv.hostPlatform.isLinux [bubblewrap socat])}
    runHook postInstall
  '';

  meta = {
    description = "Claude Code, Anthropic's agentic coding CLI";
    homepage = "https://claude.com/claude-code";
    license = lib.licenses.unfree;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode];
    mainProgram = "claude";
    platforms = ["x86_64-linux" "aarch64-linux" "aarch64-darwin"];
  };
}
