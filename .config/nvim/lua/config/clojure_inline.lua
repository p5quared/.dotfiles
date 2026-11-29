local M = {}
local bracket_hl = 'ClojureInlineBracket'
local prefix = '=> [[ '
local max_bytes, max_lines = 8192, 20

local function highlight_groups(text)
	local query = vim.treesitter.query.get('clojure', 'highlights')
	local tree = vim.treesitter.get_string_parser(text, 'clojure'):parse()[1]
	local groups, priorities = {}, {}

	for id, node, metadata in query:iter_captures(tree:root(), text) do
		local capture = query.captures[id]
		if capture:sub(1, 1) ~= '_' and capture ~= 'spell' and capture ~= 'nospell' then
			local group = '@' .. capture .. '.clojure'
			local attrs = metadata[id]
			local priority = tonumber(metadata.priority or (attrs and attrs.priority)) or vim.hl.priorities.treesitter
			local range = vim.treesitter.get_range(node, text, attrs)
			-- Tree-sitter ranges are half-open byte offsets, while Lua strings start at 1.
			for byte = range[3] + 1, range[6] do
				if priority >= (priorities[byte] or 0) then
					groups[byte], priorities[byte] = group, priority
				end
			end
		end
	end
	return groups
end

local function preview_lines(text)
	-- Limit only the ghost text, not Conjure's log or result register.
	local clipped = #text > max_bytes
	if clipped then
		local next_byte = max_bytes + 1
		text = text:sub(1, next_byte + vim.str_utf_start(text, next_byte) - 1)
	else
		text = text:gsub('\r?\n$', '')
	end
	text = text:gsub('\r\n', '\n')
	local lines = vim.split(text, '\n', { plain = true })
	if #lines > max_lines then
		for i = #lines, max_lines + 1, -1 do
			lines[i] = nil
		end
		text = table.concat(lines, '\n')
		clipped = true
	end

	local ok, groups = pcall(highlight_groups, text)
	groups = ok and groups or {}
	local result, offset = {}, 0
	for i, line in ipairs(lines) do
		local chunks = { i == 1 and { prefix, bracket_hl } or { string.rep(' ', #prefix), 'Normal' } }
		local first = 1
		for byte = 2, #line + 1 do
			if byte > #line or groups[offset + byte] ~= groups[offset + first] then
				chunks[#chunks + 1] = { line:sub(first, byte - 1), groups[offset + first] or 'Normal' }
				first = byte
			end
		end
		result[i] = chunks
		offset = offset + #line + 1
	end
	local last = result[#result]
	if clipped then
		last[#last + 1] = { ' …', 'Normal' }
	end
	last[#last + 1] = { ' ]]', bracket_hl }
	return result
end

function M.setup()
	local function set_bracket_color()
		vim.api.nvim_set_hl(0, bracket_hl, { fg = '#63b132' })
	end
	set_bracket_color()
	vim.api.nvim_create_autocmd('ColorScheme', {
		group = vim.api.nvim_create_augroup('ClojureInline', { clear = true }),
		callback = set_bracket_color,
	})

	local inline = require('conjure.inline')
	-- Use Conjure's namespace so its cursor-move autocmds still clear the result.
	local namespace = vim.api.nvim_create_namespace('conjure.inline')
	inline.display = function(opts)
		local buf = opts.buf or 0
		if not vim.api.nvim_buf_is_loaded(buf) then
			return
		end

		local lines = preview_lines(opts.text)
		local decoration = #lines == 1 and { virt_text = lines[1] } or { virt_lines = lines }

		inline.clear({ buf = buf })
		return pcall(vim.api.nvim_buf_set_extmark, buf, namespace, opts.line, 0, decoration)
	end
end

return M
