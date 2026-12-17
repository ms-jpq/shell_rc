.PHONY: nvim clobber.nvim

clobber: clobber.nvim
all: nvim

NVIM := ./layers/posix/home/.config/nvim

clobber.nvim:
	rm -vfr -- $(NVIM)/apriori/{lsp,fmt,mappings}.json

nvim: $(NVIM)/apriori/lsp.json
$(NVIM)/apriori/lsp.json: $(NVIM)/lsp.yml makelib/nvim.mk
	'$(TOOLS)yq' -p yaml -o json '.' < '$<' > '$@'

nvim: $(NVIM)/apriori/fmt.json
$(NVIM)/apriori/fmt.json: $(NVIM)/libexec/language-map.jq $(NVIM)/language-map.json $(HELIX)/languages.json
	'$(TOOLS)jq' --exit-status --from-file '$<' --slurpfile lmap '$(NVIM)/language-map.json' < '$(HELIX)/languages.json' > '$@'

nvim: $(NVIM)/apriori/mappings.json
$(NVIM)/apriori/mappings.json: $(NVIM)/libexec/ft_map.lua makelib/nvim.mk
	if command -v -- '$(TOOLS)nvim' > /dev/null; then
		'$(TOOLS)nvim' -l '$<'
	else
		printf -- '%s' '{}'
	fi > '$@'
