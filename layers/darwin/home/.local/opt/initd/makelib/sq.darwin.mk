conf: $(SHARE)/org.Sequoia-PGP.sequoia/sq/config.toml

$(SHARE)/org.Sequoia-PGP.sequoia/sq/config.toml: | $(CONFIG)/sequoia/sq/config.toml
	mkdir -p -- '$(@D)'
	ln -sTnfr -- '$|' '$@'
