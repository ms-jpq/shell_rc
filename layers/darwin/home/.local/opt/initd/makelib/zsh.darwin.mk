zsh: $(BIN)/sh

$(BIN)/sh: makelib/zsh.darwin.mk | package.nix $(BIN)
	ln -v -sTnf -- ../nix/bin/dash '$@'
