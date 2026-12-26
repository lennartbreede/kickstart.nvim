local M = {}

function M.current_file()
  local file = vim.api.nvim_buf_get_name(0)
  local ft = vim.bo.filetype
  if file == '' or vim.bo.buftype ~= '' then
    vim.notify('Open a saved Rust, Zig, Python, Odin, or Swift file first.', vim.log.levels.WARN)
    return
  end
  local supported = { rust = true, zig = true, python = true, odin = true, swift = true }
  if not supported[ft] then
    vim.notify('Run supports Rust, Zig, Python, Odin, and Swift files.', vim.log.levels.WARN)
    return
  end

  local cwd = vim.fs.dirname(file)
  local command, executable, output
  if ft == 'python' then
    executable = 'python3'
    command = { executable, file }
  elseif ft == 'odin' then
    executable = 'odin'
    command = { executable, 'run', '.' }
  elseif ft == 'swift' then
    executable = 'swift'
    local root = vim.fs.root(file, 'Package.swift')
    cwd = root or cwd
    command = root and { executable, 'run' } or { executable, file }
  elseif ft == 'zig' then
    executable = 'zig'
    local root = vim.fs.root(file, 'build.zig')
    cwd = root or cwd
    command = root and { executable, 'build', 'run' } or { executable, 'run', file }
  else
    local root = vim.fs.root(file, 'Cargo.toml')
    cwd = root or cwd
    executable = root and 'cargo' or 'rustc'
    if root then
      command = { executable, 'run' }
    else
      output = vim.fn.tempname()
      command = { 'sh', '-c', 'rustc ' .. vim.fn.shellescape(file) .. ' -o ' .. vim.fn.shellescape(output) .. ' && ' .. vim.fn.shellescape(output) }
    end
  end

  if vim.fn.executable(executable) ~= 1 then
    vim.notify('Cannot find ' .. executable .. ' in PATH.', vim.log.levels.ERROR)
    return
  end
  vim.cmd 'write'
  vim.cmd 'botright 12new'
  local job = vim.fn.jobstart(command, {
    term = true,
    cwd = cwd,
    on_exit = function()
      if output then vim.fn.delete(output) end
    end,
  })
  if job <= 0 then
    vim.notify('Failed to start code runner.', vim.log.levels.ERROR)
    return
  end
  vim.cmd 'startinsert'
end

return M
