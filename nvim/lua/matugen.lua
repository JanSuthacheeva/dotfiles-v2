 local M = {}

function M.setup()
  require('base16-colorscheme').setup({
    base00 = '#e1e2e7',
    base01 = '#d0d5e3',
    base02 = '#c4c8da',
    base03 = '#848cb5',
    base04 = '#6172b0',
    base05 = '#3760bf',
    base06 = '#3760bf',
    base07 = '#3760bf',
    base08 = '#f52a65',
    base09 = '#b15c00',
    base0A = '#8c6c3e',
    base0B = '#587539',
    base0C = '#007197',
    base0D = '#2e7de9',
    base0E = '#9854f1',
    base0F = '#c64343',
  })

  local hi = function(group, opts)
    vim.api.nvim_set_hl(0, group, opts)
  end

  -- telescope.nvim
  hi('TelescopeNormal',         { fg = '#3760bf',          bg = '#e1e2e7' })
  hi('TelescopeBorder',         { fg = '#848cb5',             bg = '#e1e2e7' })
  hi('TelescopePromptNormal',   { fg = '#3760bf',          bg = '#e1e2e7' })
  hi('TelescopePromptBorder',   { fg = '#848cb5',             bg = '#e1e2e7' })
  hi('TelescopePromptPrefix',   { fg = '#2e7de9',             bg = '#e1e2e7' })
  hi('TelescopePromptCounter',  { fg = '#3760bf',  bg = '#e1e2e7' })
  hi('TelescopePromptTitle',    { fg = '#e1e2e7',             bg = '#2e7de9' })
  hi('TelescopePreviewTitle',   { fg = '#e1e2e7',             bg = '#9854f1' })
  hi('TelescopeResultsTitle',   { fg = '#e1e2e7',             bg = '#118c74' })
  hi('TelescopeSelection',      { fg = '#3760bf',          bg = '#c4c8da' })
  hi('TelescopeSelectionCaret', { fg = '#2e7de9',             bg = '#c4c8da' })
  hi('TelescopeMatching',       { fg = '#2e7de9',             bold = true })

  -- mini.pick
  hi('MiniPickNormal',         { fg = '#3760bf',          bg = '#e1e2e7' })
  hi('MiniPickBorder',         { fg = '#848cb5',             bg = '#e1e2e7' })
  hi('MiniPickPrompt',   { fg = '#3760bf',          bg = '#e1e2e7' })
  hi('MiniPickPromptPrefix',   { fg = '#2e7de9',             bg = '#e1e2e7' })
  hi('MiniPickBorderText',    { fg = '#e1e2e7',             bg = '#2e7de9' })
  hi('MiniPickMatchCurrent',      { fg = '#3760bf',          bg = '#c4c8da' })
  hi('MiniPickPromptCaret', { fg = '#2e7de9',             bg = '#c4c8da' })
  hi('MiniPickMatchRanges',       { fg = '#2e7de9',             bold = true })
  -- Transparent background so the terminal shows through. Applied here (rather
  -- than a one-shot VimEnter autocmd) so it re-applies on every matugen reload,
  -- which re-runs base16 and would otherwise restore solid backgrounds. The
  -- gutter groups are included so line numbers and signs stay transparent too;
  -- :highlight merges, keeping each group's existing foreground.
  local transparent = {
    'Normal', 'NormalNC', 'NonText', 'EndOfBuffer',
    'LineNr', 'LineNrAbove', 'LineNrBelow', 'CursorLineNr',
    'SignColumn', 'FoldColumn',
  }
  for _, group in ipairs(transparent) do
    vim.cmd(('highlight %s guibg=none ctermbg=none'):format(group))
  end
end

-- Register a signal handler for SIGUSR1 (matugen updates).
-- The handler re-requires this module, which re-runs the code below, so the
-- previous handle is stopped first; otherwise handlers double on every signal.
if _G.__matugen_signal then
  _G.__matugen_signal:stop()
  _G.__matugen_signal:close()
end

local signal = vim.uv.new_signal()
_G.__matugen_signal = signal
signal:start(
  'sigusr1',
  vim.schedule_wrap(function()
    package.loaded['matugen'] = nil
    require('matugen').setup()
  end)
)

return M
