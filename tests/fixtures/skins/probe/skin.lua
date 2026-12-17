-- The probe skin (morf's examples/skins/probe), with a heading of its own
-- on eva's desktop: square, monospace, a fixed palette; it jumps and flashes.
return {
  api = 1, id = "probe", name = "Probe", about = "square, monospace, a fixed palette; it jumps and flashes",
  palette = "skins.probe.palette",
  tokens = "skins.probe.tokens",
  motion = "skins.probe.motion",
  draw = { "skins.probe.draw", "skins.probe.desk" },
}
