-- After [ / ] drill-down, show only the selected character's own lookup result.
local M = {}

function M.func(input, env)
    local ctx = env.engine.context
    local selected = ctx:get_property("local_pinyin_selected_character")
    local code = ctx:get_property("local_pinyin_selected_code")
    local active = selected ~= "" and ctx.input == code
        and ctx.composition:back() and ctx.composition:back():has_tag("pinyin_lookup")
    for cand in input:iter() do
        if not active or cand.text == selected then yield(cand) end
    end
end

return M
