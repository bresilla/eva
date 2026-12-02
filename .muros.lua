-- build.bresilla.com builds each v* release of eva and pins it in the bresilla cache.
local muros = require("muros")

muros.trigger = { mode = "tag", branches = { "main" }, tags = { "v*" }, manual = true }
muros.cache = {
    default = "bresilla",
    pin = true,
    pin_name = "{name}-{system}",
}

muros.recipe { name = "release", attribute = "release" }
