# Standalone ARM Homebrew. Keep the Nix generation until workflows are tested.
# First install pinentry-mac on its own and verify it before changing gpg-agent.conf.
brew "pinentry-mac"

%w[
  adwaita-icon-theme ansible at-spi2-core bash bat btop cairo cmake
  fastfetch fd ffmpeg ffmpegthumbnailer fontforge fzf gh ghostscript
  girara git git-lfs glow gnupg graphviz gtk+3 helm hledger htop
  httpie imagemagick iproute2mac irssi jq just k9s kind lazydocker
  lazygit libomp librsvg lua luarocks mas minikube ncdu neovim
  nmap node nvtop openssl@4 pandoc pass pass-otp pkgconf podman
  poppler portaudio pstree ripgrep sphinx-doc tesseract tmux tree
  tree-sitter tree-sitter-cli tuicr uv watch wget zig
].each { |name| brew name }

tap "hashicorp/tap"
brew "hashicorp/tap/terraform"

%w[
  betterdisplay keycastr localsend omniwm swiftbar mactex-no-gui
].each { |name| cask name }

# No devenv or mkalias. macOS provides /usr/bin/file and pbcopy; the Bash
# clipboard helper only uses xclip as a fallback outside that macOS path.
