
local M = {}

-- 只处理纯汉字候选；英文、符号、混合短语不参与。
local function han_count(text)
  if not text or text == "" then return nil end
  local ok, len = pcall(utf8.len, text)
  if not ok or not len then return nil end
  for _, cp in utf8.codes(text) do
    if not ((cp >= 0x3400 and cp <= 0x9FFF)
      or (cp >= 0x20000 and cp <= 0x323AF)) then
      return nil
    end
  end
  return len
end

-- 多字候选必须提供可验证的逐字拼音，不能在整段输入中猜测边界。
-- 返回最后一个音节的零基起点。单字沿用原有范围。
local function last_syllable_start(cand, raw, count, start, finish)
  if count == 1 then return start end
  local preedit = cand.preedit
  if type(preedit) ~= "string" or preedit:find("[^a-z '%s]") then return nil end
  local syllables = {}
  for syllable in preedit:gmatch("[a-z]+") do
    syllables[#syllables + 1] = syllable
  end
  if #syllables ~= count then return nil end
  local code = raw:sub(start + 1, finish)
  if code:find("[^a-z '%s]") then return nil end
  local joined = table.concat(syllables)
  if code:gsub("[ '%s]", "") ~= joined then return nil end
  local preceding = #joined - #syllables[#syllables]
  local seen = 0
  for i = 1, #code do
    if code:sub(i, i):match("[a-z]") then
      if seen == preceding then return start + i - 1 end
      seen = seen + 1
    end
  end
  return nil
end

-- 查找需要保留的 g
local function find_boundary(raw, start, finish)
  -- 跳过当前候选的第一个字母
  local pos = raw:find("g", start + 2, true)
  if not pos then return nil end

  local boundary = pos - 1
  if boundary > start and boundary < finish then
    -- 兼容旧输入习惯：音节交界处输入 gg 时，当前候选消耗前一个 g，
    -- 后一个 g 留给下一音节。仅调整选词范围，不改写原始编码。
    if raw:sub(pos + 1, pos + 1) == "g" then
      boundary = boundary + 1
    end
    return boundary
  end

  return nil
end

function M.func(input, env)
  local ctx = env.engine.context
  local raw = ctx.input or ""

  local disabled =
    ctx:get_option("ascii_mode")
    or ctx:get_option("programmer_english")

  for cand in input:iter() do
    local count = not disabled and han_count(cand.text)
    if count then
      local start = cand._start
      local finish = cand._end

      if type(start) == "number"
        and type(finish) == "number" then

        local syllable_start = last_syllable_start(cand, raw, count, start, finish)
        local boundary = syllable_start and find_boundary(raw, syllable_start, finish)

        if boundary then
          -- Phrase / Simple 支持直接设置 preedit；Shadow / Uniquified
          -- 仍从被包装候选读取文本，不能仅修改外层范围。
          local kind = cand:get_dynamic_type()
          if kind == "Phrase" or kind == "Simple" then
            -- preedit 与截短后的范围同步，避免剩余 g 重复显示。
            cand.preedit = raw:sub(start + 1, boundary)
            cand._end = boundary
          end
        end
      end
    end

    yield(cand)
  end
end

return M
