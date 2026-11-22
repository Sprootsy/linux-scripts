-- gopls settings: https://go.dev/gopls/settings
--
-- Files in lsp/ are read from 'runtimepath' by vim.lsp.config() and merged on
-- top of nvim-lspconfig's defaults. This one lives under after/ so it is read
-- last and wins over nvim-lspconfig's lsp/gopls.lua.
return {
    -- Neovim 0.12 has no 'gotmpl' filetype, so drop it to avoid an
    -- "Unknown filetype" warning in :checkhealth vim.lsp.
    filetypes = { "go", "gomod", "gowork" },
    settings = {
        gopls = {
            -- nvim-lspconfig forces this on for backwards compatibility, but
            -- gopls no longer advertises it by default and the forced
            -- requests fill the LSP log with "context canceled" errors.
            semanticTokens = false,

            -- Stricter gofmt.
            gofumpt = true,

            -- Enable the staticcheck analyzer suite.
            staticcheck = true,
            analyses = {
                unusedparams = true,
                shadow = true,
            },

            -- Insert parameter placeholders in completion snippets.
            usePlaceholders = true,

            -- Inlay hints (enabled per buffer in profile/default.lua).
            hints = {
                assignVariableTypes = true,
                compositeLiteralFields = true,
                compositeLiteralTypes = true,
                constantValues = true,
                functionTypeParameters = true,
                parameterNames = true,
                rangeVariableTypes = true,
            },
        },
    },
    on_attach = function(_, bufnr)
        -- gopls cannot rewrite imports on file rename by itself, and
        -- Neovim does not implement workspace/willRenameFiles, so fix
        -- imports on save instead. This runs before the generic
        -- format-on-save autocmd in profile/default.lua.
        if vim.bo[bufnr].filetype ~= "go" then
            return
        end
        vim.api.nvim_create_autocmd("BufWritePre", {
            group = vim.api.nvim_create_augroup("gopls-organize-imports-" .. bufnr, { clear = true }),
            buffer = bufnr,
            callback = function()
                local c = vim.lsp.get_clients({
                    bufnr = bufnr,
                    name = "gopls",
                    method = "textDocument/codeAction",
                })[1]
                if not c then
                    return
                end
                local params = {
                    textDocument = vim.lsp.util.make_text_document_params(bufnr),
                    range = {
                        start = { line = 0, character = 0 },
                        ["end"] = { line = 0, character = 0 },
                    },
                    context = { only = { "source.organizeImports" }, diagnostics = {} },
                }
                local resp = c:request_sync("textDocument/codeAction", params, 1000, bufnr)
                for _, action in ipairs((resp and resp.result) or {}) do
                    if action.edit then
                        vim.lsp.util.apply_workspace_edit(action.edit, c.offset_encoding)
                    end
                    if action.command then
                        c:exec_cmd(action.command, { bufnr = bufnr })
                    end
                end
            end,
        })
    end,
}
