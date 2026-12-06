-- Keep the upstream Hangul speller unchanged; P starts a pinyin lookup.
local upstream = require("mungyeong/mungyeong_hangul_speller")

local M = {init = upstream.init, fini = upstream.fini}

function M.func(key_event, env)
    if env.engine.context.input == "" and key_event.keycode == string.byte("P") and
        not key_event:release() and not key_event:ctrl() and
        not key_event:alt() and not key_event:super() then
        return 2 -- kNoop: leave the prefix to Rime's recognizer
    end
    return upstream.func(key_event, env)
end

return M
