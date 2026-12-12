-- sj 输出精确到秒的本地日期时间。
local function translator(input, seg, env)
    if input ~= "sj" then
        return
    end

    local ctx = env.engine.context
    if ctx:get_option("ascii_mode") or ctx:get_option("programmer_english") then
        return
    end

    local text = os.date("%Y-%m-%d %H:%M:%S", os.time())
    local candidate = Candidate("local_datetime", seg.start, seg._end, text, "")
    candidate.quality = 100
    yield(candidate)
end

return translator
