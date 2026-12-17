.PHONY: helix clobber.helix

clobber: clobber.helix
all: helix

HELIX := ./layers/posix/home/.config/helix

$(VAR)/helix: | $(VAR)
	./libexec/git-sync.sh https://github.com/helix-editor/helix '$@'

$(VAR)/helix.lang.toml: | $(VAR)/helix
	cp -- '$|/languages.toml' '$@'

clobber.helix:
	rm -vfr -- $(HELIX)/languages.toml $(VAR)/helix.lang.toml $(VAR)/helix

helix: $(HELIX)/languages.toml
$(HELIX)/languages.toml: $(VAR)/helix.lang.toml $(HELIX)/libexec/languages.jq $(HELIX)/languages.json makelib/helix.mk
	'$(TOOLS)yq' -p toml -o json '.' < '$<' |
		'$(TOOLS)jq' --exit-status --from-file '$(HELIX)/libexec/languages.jq' --slurpfile user '$(HELIX)/languages.json' |
		'$(TOOLS)yq' -p json -o toml '.' > '$@'
