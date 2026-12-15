local ttt = require("ttt")
local settings = require("ttt.settings")
local sys = require("ttt.system")

ttt.on_install(function()
  local home = sys.env("HOME")
  assert(home ~= "", "Set HOME before installing Bash Debugger; on Windows, run ttt inside WSL.")
  local root = home .. "/.local/share/bash-debug/extension"
  local function launch(program)
    return {
      program = program,
      cwd = "${workspaceFolder}",
      pathBash = "bash",
      pathBashdb = root .. "/bashdb_dir/bashdb",
      pathBashdbLib = root .. "/bashdb_dir",
      pathCat = "cat",
      pathMkfifo = "mkfifo",
      pathPkill = ttt.platform() == "darwin" and "/usr/bin/pkill" or "pkill",
      args = {},
      argsString = "",
      env = {BASH_ENV = ""},
      terminalKind = "debugConsole",
    }
  end

  local target = launch("${workspaceFolder}/main.sh")
  target.name = "Launch Bash script"
  target.request = "launch"
  settings.set_default("debug.adapters.bashdb", {
    command = {"node", root .. "/out/bashDebug.js"},
    transport = "stdio",
    languages = {"shellscript"},
    markers = {"*.sh", "*.bash", ".bashrc", ".bash_profile"},
    fileLaunch = launch("${file}"),
    configurations = {target},
  })
end)
