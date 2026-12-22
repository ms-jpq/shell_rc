zsh: $(BIN)/sh

$(BIN)/sh: makelib/zsh.darwin.mk | pkg $(BIN)
	ln -v -sTnf -- ../nix/bin/dash '$@'
