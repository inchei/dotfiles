-- In P lookup, [ / ] drill from the selected word into its first / last character.
-- Keep the selection in a context property so no character is committed.
local M = {}
local selected_key = "local_pinyin_selected_character"
local code_key = "local_pinyin_selected_code"

function M.init(env)
    local name = env.engine.schema.config:get_string("pinyin_lookup/dictionary")
    env.reverse = ReverseLookup(name)
end

function M.func(key, env)
    if key:release() or key:ctrl() or key:alt() or key:super() then return 2 end
    local first = key:repr() == "bracketleft"
    if not first and key:repr() ~= "bracketright" then return 2 end
    local ctx = env.engine.context
    local seg = ctx.composition:back()
    if not seg or not seg:has_tag("pinyin_lookup") or not ctx:has_menu() then return 2 end
    local cand = ctx:get_selected_candidate()
    if not cand or utf8.len(cand.text) < 2 then return 2 end

    local char = first and cand.text:sub(1, utf8.offset(cand.text, 2) - 1)
        or cand.text:sub(utf8.offset(cand.text, -1))
    local input = ctx.input:sub(2):gsub("'", "")
    local match
    for code in (env.reverse:lookup(char) or ""):gmatch("%S+") do
        local compact = code:gsub("'", "")
        if (first and input:sub(1, #compact) == compact)
            or (not first and input:sub(-#compact) == compact) then
            if not match or #compact > #match then match = compact end
        end
    end
    if not match then return 2 end

    ctx:clear()
    ctx:set_property(selected_key, char)
    ctx:set_property(code_key, "P" .. match)
    ctx:push_input("P" .. match)
    return 1
end

return M
