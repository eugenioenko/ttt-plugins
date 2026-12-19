local ttt = require("ttt")
local settings = require("ttt.settings")

local extensions = {"f", "f77", "for", "f90", "f95", "f03", "f08", 
        "f18", "fpp", "pf" }

ttt.on_install(function()
  for _, ext in ipairs(extensions) do
    settings.set("formatters." .. ext, "findent")
  end
end)

ttt.on_uninstall(function()
  for _, ext in ipairs(extensions) do
    settings.set("formatters." .. ext, nil)
  end
end)
