.PHONY: init

init: $(BIN)

INITD := layers/nix/home/.local/opt/initd

$(BIN): | $(VAR)/nix
$(VAR)/nix: layers/posix/home/.local/opt/initd/libexec/pkgs.sh flake.nix default.nix $(INITD)/libexec/*.nix $(INITD)/packages/*/*.nix | $(VAR)
	NIX_SUDO='$(NIX_SUDO)' '$<' '$@'
