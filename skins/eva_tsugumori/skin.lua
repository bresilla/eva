-- Eva's Tsugumori skin extension built on top of Morf's shipped `tsugumori` kit skin.
-- Inheriting `tsugumori` gives Eva apps every Morf kit widget while letting Eva
-- override tokens and attach custom gadgets/vocabularies freely.
return {
  id = "eva_tsugumori",
  label = "Eva Tsugumori",
  extends = "tsugumori",
  variants = {
    dark = {
      accent = "#e28b6b",
      window_bg = "#111318",
      card_bg = "#191c24",
      header_bg = "#151820",
    },
    light = {
      accent = "#c4623e",
      window_bg = "#f4f1ea",
      card_bg = "#ffffff",
      header_bg = "#ebe6dc",
    },
  },
}
