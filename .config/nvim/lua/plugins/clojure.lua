return {
	{
		'Olical/conjure',
		branch = 'main',
		ft = 'clojure',
		init = function()
			vim.g['conjure#filetypes'] = { 'clojure' }
			vim.g['conjure#filetype_suffixes#clojure'] = { 'clj', 'cljs', 'cljc' }
			vim.g['conjure#mapping#doc_word'] = 'gk' -- Leave K to LSP.
			vim.g['conjure#client#clojure#nrepl#connection#default_host'] = '127.0.0.1'
			vim.g['conjure#client#clojure#nrepl#connection#auto_repl#enabled'] = false
			vim.g['conjure#client#clojure#nrepl#eval#auto_require'] = false
			vim.g['conjure#eval#inline#prefix'] = ''
		end,
		config = function()
			require('config.clojure_inline').setup()
		end,
	},
	{
		'julienvincent/nvim-paredit',
		ft = 'clojure',
		opts = { filetypes = { 'clojure' } },
	},
}
