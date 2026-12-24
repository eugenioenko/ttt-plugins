local ttt = require("ttt")
local settings = require("ttt.settings")

local extensions = {
  "f", "F", "f77", "F77", "for", "FOR",
  "f90", "F90", "f95", "F95", "f03", "F03",
  "f08", "F08", "f18", "F18", "fpp", "FPP", "pf", "PF"
}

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
