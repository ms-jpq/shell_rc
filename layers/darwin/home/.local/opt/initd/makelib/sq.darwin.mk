conf: $(BIN)/gpg $(SHARE)/org.Sequoia-PGP.sequoia/sq/config.toml

$(BIN)/gpg: makelib/sq.darwin.mk | pkg $(BIN)
	ln -sTnf -- ../nix/bin/gpg-sq '$@'

$(SHARE)/org.Sequoia-PGP.sequoia/sq/config.toml: | $(CONFIG)/sequoia/sq/config.toml
	mkdir -p -- '$(@D)'
	ln -sTnfr -- '$|' '$@'
