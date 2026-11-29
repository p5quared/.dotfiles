-- INFO: Decide whether a Trouble LSP document symbol is private.
-- LSP has no visibility field, so each language gets its own rule, based on
-- what its server actually reports.

local M = {}

-- Source text from the start of the declaration up to the symbol's name,
-- e.g. "/// docs\n#[derive(Debug)]\npub struct " or "@Override\n    private void ".
local function header(item)
	if not (item.buf and item.range) then
		return ""
	end
	local s, e = item.range.pos, item.pos
	local ok, lines = pcall(vim.api.nvim_buf_get_text, item.buf, s[1] - 1, s[2], e[1] - 1, e[2], {})
	if not ok then
		return ""
	end
	local text = table.concat(lines, "\n")
		:gsub("/%*.-%*/", "")  -- block and doc comments
		:gsub("//[^\n]*", "")  -- line and rust doc comments
		:gsub("#!?%b[]", "")   -- rust attributes
		:gsub("@[%w_.]+%b()", "") -- annotations / decorators with args
	return text
end

local function has_word(text, word)
	return text:find("%f[%w_]" .. word .. "%f[^%w_]") ~= nil
end

local function last_segment(name)
	return name:match("[^.:]+$") or name
end

local function rust_private(item)
	local sym, parent = item.item.symbol, item.parent and item.parent.item.symbol
	if sym.name:match("^impl ") then
		return false
	end
	if parent then
		local pkind = item.parent.item.kind
		-- trait items, trait impl items and enum variants carry no `pub` but are public
		if pkind == "Interface" or pkind == "Enum" or parent.name:match("^impl .+ for ") then
			return false
		end
	end
	return not has_word(header(item), "pub")
end

local function ts_private(item)
	return item.item.symbol.name:sub(1, 1) == "#" or has_word(header(item), "private")
end

local rules = {
	python = function(item)
		local name = item.item.symbol.name
		return name:sub(1, 1) == "_" and not name:match("^__.+__$")
	end,
	go = function(item)
		-- gopls names methods "(*Recv).name": unexported if either part is lowercase
		local name = item.item.symbol.name
		local recv, method = name:match("^%(%*?([^)]+)%)%.(.+)$")
		if recv then
			return recv:match("^[%l_]") ~= nil or method:match("^[%l_]") ~= nil
		end
		return name:match("^[%l_]") ~= nil
	end,
	rust = rust_private,
	java = function(item)
		return has_word(header(item), "private")
	end,
	typescript = ts_private,
	typescriptreact = ts_private,
	javascript = ts_private,
	javascriptreact = ts_private,
	clojure = function(item)
		return item.item.symbol.detail == "private"
	end,
	lua = function(item)
		if last_segment(item.item.symbol.name):sub(1, 1) == "_" then
			return true
		end
		-- lua_ls starts the range after `local`, so look at what precedes it on the line
		local pos = item.range and item.range.pos
		if item.item.kind ~= "Function" or not (item.buf and pos) then
			return false
		end
		local line = vim.api.nvim_buf_get_lines(item.buf, pos[1] - 1, pos[1], false)[1] or ""
		return line:sub(1, pos[2]):match("local%s+$") ~= nil
	end,
}

-- Items are rebuilt whenever the buffer changes, so caching per item is safe.
local cache = setmetatable({}, { __mode = "k" })

local function is_private(item)
	local cached = cache[item]
	if cached == nil then
		local rule = item.buf and item.item.symbol and rules[vim.bo[item.buf].filetype]
		cached = rule and rule(item) or false
		cache[item] = cached
	end
	return cached
end

-- Hide private symbols and anything nested inside one. Without the ancestor
-- check, Trouble would re-parent the children of a hidden symbol to the root.
function M.is_public(item)
	while item do
		if is_private(item) then
			return false
		end
		item = item.parent
	end
	return true
end

return M
