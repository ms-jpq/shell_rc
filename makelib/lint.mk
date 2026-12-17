.PHONY: lint mypy shellcheck hadolint tsc lualint

lint: mypy shellcheck hadolint tsc lualint

mypy: $(BIN)
	git ls-files --deduplicate -z -- '*.py' | xargs -r -0 -- '$</mypy' --

shellcheck: $(BIN)
	git ls-files --deduplicate -z -- '*.*sh' | grep -E -z -v -e '\.jsh$$' | xargs -r -0 -- '$</shellcheck' --

hadolint: $(BIN)
	git ls-files --deduplicate -z -- '*Dockerfile' | xargs -r -0 -- '$</hadolint' --

node_modules/.package-lock.json: package.json | $(BIN)
	'$|/npm' install --ignore-scripts --no-package-lock

tsc: $(BIN) node_modules/.package-lock.json
	'$</tsc' --noEmit

lualint: $(BIN) | $(TMP)
	mkdir -v -p -- '$(TMP)/luals'
	'$</lua-language-server' --check '.' --configpath '.luarc.json' --logpath '$(TMP)/luals' --checklevel Warning
