-- Use the upstream Hangul speller only for the temporary `om` segment.
-- Outside it, 白霜 keeps handling its own input, including ` aux codes.
local upstream = require("mungyeong/mungyeong_hangul_speller")

local M = {init = upstream.init, fini = upstream.fini}

function M.func(key_event, env)
    local context = env.engine.context
    local last_seg = context.composition:back()
    local input = context.input

    if last_seg then
        if not last_seg:has_tag("mungyeong") and
            (last_seg.start ~= 0 or input ~= env.prefix) then
            return 2 -- kNoop
        end
    elseif env.prefix ~= "" then
        return 2 -- kNoop
    end

    return upstream.func(key_event, env)
end

return M
