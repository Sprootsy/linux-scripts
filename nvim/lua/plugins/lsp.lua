return {
    -- Per-server configuration lives in after/lsp/<server>.lua, which
    -- vim.lsp.config() reads from 'runtimepath' and merges on top of
    -- nvim-lspconfig's defaults. Servers are installed by Mason (see
    -- lua/plugins/mason.lua) and enabled by mason-lspconfig's
    -- automatic_enable.
    "neovim/nvim-lspconfig",
    dependencies = { "mason-org/mason.nvim" },
}
