.PHONY: hammerspoon

$(VAR)/hammerspoon/EmmyLua.spoon/init.lua: | $(VAR)
	URI='https://github.com/Hammerspoon/Spoons/raw/master/Spoons/EmmyLua.spoon.zip'
	mkdir -v -p -- '$(VAR)/hammerspoon'
	$(CURL) -- "$$URI" | bsdtar --extract --file - --directory '$(VAR)/hammerspoon'

hammerspoon: $(VAR)/hammerspoon/EmmyLua.spoon/init.lua
	LUA='package.path = package.path .. ";$(CURDIR)/var/hammerspoon/?.spoon/init.lua"; hs.loadSpoon("EmmyLua")'
	hs -a -q -c "$$LUA"
