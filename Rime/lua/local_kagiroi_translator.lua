-- Suppress Kagiroi's own candidates in pinyin lookup compositions.
local upstream = require("kagiroi/kagiroi_translator")

local M = {init = upstream.init, fini = upstream.fini}

function M.func(input, seg, env)
    if seg:has_tag("pinyin_lookup") then
        return
    end
    return upstream.func(input, seg, env)
end

return M
