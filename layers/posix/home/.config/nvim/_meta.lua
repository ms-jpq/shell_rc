---@meta

---@class vim.Option
---@field append? fun(self: vim.Option, value: string|string[])
---@field remove? fun(self: vim.Option, value: string|string[])

-- TODO: LuaLS cannot resolve nvim 0.13's variadic generics.
---@class vim.Iter
---@field each fun(self: vim.Iter, f: fun(...))
---@field map fun(self: vim.Iter, f: fun(...): ...): vim.Iter
---@field filter fun(self: vim.Iter, f: fun(...): boolean): vim.Iter
---@field find fun(self: vim.Iter, f: fun(...): boolean): ...
---@field any fun(self: vim.Iter, f: fun(...): boolean): boolean
---@field fold fun(self: vim.Iter, init: any, f: fun(...): any): any
---@field flatten fun(self: vim.Iter, depth?: integer): vim.Iter
