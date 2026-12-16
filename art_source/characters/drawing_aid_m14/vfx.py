"""M14 small effect sprites, hand-specified pixel by pixel (16x16 frames): the Blood Veil mist puff (trail)
and the takedown glint. No outline (effects, Art Bible 8.3); no baseline (centred)."""

PUFF_LEGEND = {"O": "Night 1", "E": "Night 2", "m": "Night 3", "c": "Night 4", "C": "Night 5",
               "q": "Crimson 1", "Q": "Crimson 2"}
_ = "................"
PUFF = [
    ("veil_mist_0", [_, _, _, _, _,
                     "......C.........",
                     ".....CcmE.......",
                     "....CmEqEm......",
                     "....cEqQqEm.....",
                     "....mEEqEEO.....",
                     ".....OEEEO......",
                     "......OOO.......",
                     _, _, _, _]),
    ("veil_mist_1", [_, _, _, _, _,
                     ".....C...c......",
                     "....CmcEm.C.....",
                     "...cmE.qEEm.....",
                     "...mE.qE.Em.....",
                     "...OEmE.mEO.....",
                     "....OE..EO......",
                     ".....O.O........",
                     _, _, _, _]),
    ("veil_mist_2", [_, _, _, _,
                     "......c.........",
                     "...c..m....C....",
                     "..cmE....cmE....",
                     "..mEO.q..mEO....",
                     "...O.....OE.....",
                     "......mE........",
                     "......OO........",
                     _, _, _, _, _]),
    ("veil_mist_3", [_, _, _,
                     ".......c........",
                     "..c.........C...",
                     _,
                     "...m.....c......",
                     "..........m.....",
                     ".....m..........",
                     _, _, _, _, _, _, _]),
]

GLINT_LEGEND = {"Q": "Crimson 2", "R": "Crimson 3", "r": "Crimson 4", "p": "Crimson 5"}
GLINT = [
    ("takedown_glint_0", [_, _, _, _, _,
                          ".......Q........",
                          ".......R........",
                          ".....QrprQ......",
                          ".......R........",
                          ".......Q........",
                          _, _, _, _, _, _]),
    ("takedown_glint_1", [_, _, _, _,
                          ".......Q........",
                          ".......R........",
                          ".....Q.r.Q......",
                          "...QRrrprrRQ....",
                          ".....Q.r.Q......",
                          ".......R........",
                          ".......Q........",
                          _, _, _, _, _]),
]
for name, frames in (("puff", PUFF), ("glint", GLINT)):
    for n, rows in frames:
        assert len(rows) == 16 and all(len(r) == 16 for r in rows), (n, [len(r) for r in rows], len(rows))
