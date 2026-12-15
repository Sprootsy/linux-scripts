local function notify_lsp_file_rename(source, destination)
    local files = {
        {
            oldUri = vim.uri_from_fname(source),
            newUri = vim.uri_from_fname(destination),
        },
    }

    for _, client in ipairs(vim.lsp.get_clients()) do
        local file_ops = client.server_capabilities.workspace
            and client.server_capabilities.workspace.fileOperations
        if file_ops and file_ops.willRename then
            client:request("workspace/willRenameFiles", { files = files }, function(err, result)
                if err then
                    local message = type(err) == "table" and err.message or tostring(err)
                    vim.notify(
                        ("LSP file rename failed (%s): %s"):format(client.name, message),
                        vim.log.levels.ERROR
                    )
                    return
                end
                if not result then
                    return
                end
                local ok, apply_err =
                    pcall(vim.lsp.util.apply_workspace_edit, result, client.offset_encoding)
                if not ok then
                    vim.notify(
                        ("Failed to apply LSP rename edits (%s): %s"):format(client.name, apply_err),
                        vim.log.levels.ERROR
                    )
                end
            end)
        end
        if file_ops and file_ops.didRename then
            client:notify("workspace/didRenameFiles", { files = files })
        end
    end
end

return {
    "nvim-neo-tree/neo-tree.nvim",
    version = "^3",
    dependencies = {
        "nvim-lua/plenary.nvim",
        "MunifTanjim/nui.nvim",
        -- optional, but recommended
        "nvim-tree/nvim-web-devicons",
    },
    opts = {
        sources = { "filesystem", "buffers", "git_status", "document_symbols" },
        reveal = true,
        source_selector = {
            winbar = true,
            statusline = false
        },
        filesystem = {
            bind_to_cwd = false, -- won't change nvim cwd based on neo-tree
            follow_current_file = {
                enabled = true
            },
            use_libuv_watcher = true,
        },
        event_handlers = {
            { -- tells lsp that a file has been renamed
                event = "file_renamed",
                handler = function(args)
                    local ok, err = pcall(notify_lsp_file_rename, args.source, args.destination)
                    if not ok then
                        vim.notify(
                            ("LSP file rename failed: %s"):format(err),
                            vim.log.levels.ERROR
                        )
                    end
                end,
            },
        },
        window = {
            mappings = {
                ["Y"] = {
                    function(state)
                        local node = state.tree:get_node()
                        local id = node:get_id()
                        vim.fn.setreg("+", id, "c")
                    end,
                    desc = "Copy relative path to clipboard"
                }
            }
        },
        default_component_configs = {
            indent = {
                with_markers = true,
                indent_marker = "│",
                last_indent_marker = "└",
                indent_size = 2,
                with_expanders = true,
                expander_collapsed = "⮞",
                expander_expanded = "🠷",
            },
            git_status = {
                symbols = {
                    -- Change type
                    added     = "➕",
                    deleted   = "➖",
                    modified  = "✏️",
                    renamed   = "➡️",
                    -- Status type
                    untracked = "❓",
                    ignored   = "❕",
                    unstaged  = "❌",
                    staged    = "✅",
                    conflict  = "⚔️",
                }
            }
        }
    },
}
