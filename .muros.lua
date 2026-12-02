-- build.bresilla.com builds eva on every push to main and pins it in the bresilla cache.
local muros = require("muros")

muros.trigger = { mode = "push", branches = { "main" }, manual = true }
muros.cache = {
    default = "bresilla",
    pin = true,
    pin_name = "{name}-{system}",
}

muros.recipe { name = "release", attribute = "release" }
