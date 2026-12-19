.PHONY: init

init: $(BIN)

INITD := layers/nix/home/.local/opt/initd

$(BIN): | $(VAR)/nix
$(VAR)/nix: flake.nix default.nix $(INITD)/libexec/*.nix $(INITD)/packages/*/*.nix | $(VAR)
	$(NIX) build --extra-experimental-features 'nix-command flakes' --impure --no-write-lock-file --no-link --profile '$@' -- .
	$(NIX)-env --profile '$@' --delete-generations +2
