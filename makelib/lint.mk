.PHONY: lint mypy shellcheck hadolint tsc lualint

lint: mypy shellcheck hadolint tsc lualint

mypy:
	git ls-files --deduplicate -z -- '*.py' | xargs -r -0 -- mypy --

shellcheck:
	git ls-files --deduplicate -z -- '*.*sh' | grep -E -z -v -e '\.jsh$$' | xargs -r -0 -- shellcheck --

hadolint:
	git ls-files --deduplicate -z -- '*Dockerfile' | xargs -r -0 -- hadolint --

node_modules/.package-lock.json: package.json
	npm install --ignore-scripts --no-package-lock

tsc: node_modules/.package-lock.json
	tsc --noEmit

lualint: | $(TMP)
	mkdir -v -p -- '$(TMP)/luals'
	VIMRUNTIME="$$(nvim --clean --headless '+lua io.write(vim.env.VIMRUNTIME)' +qa)"
	export -- VIMRUNTIME
	lua-language-server --check '.' --configpath '.luarc.json' --logpath '$(TMP)/luals' --checklevel Warning
