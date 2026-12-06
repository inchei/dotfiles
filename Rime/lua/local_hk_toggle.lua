-- Toggle Simplified and Hong Kong Traditional; Taiwan is menu-only.
local M = {}

function M.func(key, env)
    -- Match the keycode, not repr(): shifted letters may be reported as F or f.
    if key:release() or not key:ctrl() or not key:shift() or
        key:alt() or key:super() or
        (key.keycode ~= string.byte("F") and key.keycode ~= string.byte("f")) then
        return 2 -- kNoop
    end

    local context = env.engine.context
    local select_hk = not (context:get_option("zh_hk") or context:get_option("zh_tw"))
    -- Keep the three switch options mutually exclusive.
    context:set_option("zh_tw", false)
    context:set_option("zh_simp", not select_hk)
    context:set_option("zh_hk", select_hk)
    return 1 -- kAccepted
end

return M
