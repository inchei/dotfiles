-- Keep the upstream Kana speller unchanged; P starts a pinyin lookup instead.
local upstream = require("kagiroi/kagiroi_kana_speller")

local M = {init = upstream.init, fini = upstream.fini}

function M.func(key_event, env)
    local input = env.engine.context.input
    if input:sub(1, 1) == "P" or
        (input == "" and key_event.keycode == string.byte("P") and
         not key_event:release() and not key_event:ctrl() and
         not key_event:alt() and not key_event:super()) then
        return 2 -- kNoop: let recognizer handle pinyin, without converting n to ん
    end
    return upstream.func(key_event, env)
end

return M
