local M = {}
local MODE = 'programmer_english'
local LOCK = 'programmer_english_locked'
local TAG = MODE

local function active(ctx)
  return ctx:get_option(MODE)
    and not ctx:get_option('ascii_mode')
end

-- 输入处理器
M.processor = {}

function M.processor.init(env)
  local ctx = env.engine.context
  env.last_tap_signal = ctx:get_option('programmer_english_tap')
  env.had_input = false
  env.last_mode = ctx:get_option(MODE)

  -- 保持与原生中英文切换兼容
  env.option_conn =
    ctx.option_update_notifier:connect(function(c, name)

      if env.promoting_lock then return end
      if name == 'programmer_english_exit' then
        -- 先清掉双击检测，避免主动退出被误认成第二次点击并重新锁定。
        env.english_tap_time = nil
        env.return_to_chinese = false
        env.last_mode = false
        if c:get_option(MODE) then c:set_option(MODE, false) end
        if c:get_option(LOCK) then c:set_option(LOCK, false) end
        return
      end
      if name == 'programmer_english_tap' then
        local signal = c:get_option(name)
        if signal == env.last_tap_signal then return end
        env.last_tap_signal = signal
        -- 点击信号独立于显示状态：先判断双击，再提交最终模式。
        local now = rime_api.get_time_ms()
        local double = env.english_tap_time ~= nil
          and now - env.english_tap_time >= 0
          and now - env.english_tap_time <= 350
        local value = double or not c:get_option(MODE)
        env.english_tap_time = now
        if double then env.english_tap_time = nil end
        env.return_to_chinese = false
        env.promoting_lock = true
        if value and c:get_option('ascii_mode') then c:set_option('ascii_mode', false) end
        if c:get_option(MODE) ~= value then c:set_option(MODE, value) end
        if c:get_option(LOCK) ~= double then c:set_option(LOCK, double) end
        env.last_mode = value
        env.promoting_lock = false
        return
      elseif name == MODE or name == 'ascii_mode' or name == LOCK then
        -- 提交、外部切换等不能充当按钮的第二次点击。
        env.english_tap_time = nil
      end

      if name == LOCK and c:get_option(LOCK) then
        env.return_to_chinese = false
        if not c:get_option(MODE) then c:set_option(MODE, true) end
        if c:get_option('ascii_mode') then c:set_option('ascii_mode', false) end
      elseif name == LOCK and not c:get_option(LOCK) then
        if c:get_option(MODE) then c:set_option(MODE, false) end
      elseif name == MODE and not c:get_option(MODE) then
        env.return_to_chinese = false
        if c:get_option(LOCK) then c:set_option(LOCK, false) end
      elseif name == 'ascii_mode'
        and c:get_option('ascii_mode') then

        c:set_option(MODE, false)

      elseif name == MODE
        and c:get_option(MODE)
        and c:get_option('ascii_mode') then

        c:set_option('ascii_mode', false)
      end
    end)

  -- 提交时只标记，等预编辑清空后再回中文，避免在上屏过程中改变候选。
  env.commit_conn = ctx.commit_notifier:connect(function(c)
    env.english_tap_time = nil
    if active(c) and not c:get_option(LOCK)
      and c:get_commit_text():match('^[A-Za-z]+$') then
      env.return_to_chinese = true
    end
  end)
  env.update_conn = ctx.update_notifier:connect(function(c)
    if env.return_to_chinese and not c:is_composing() then
      env.return_to_chinese = false
      env.last_mode = false
      c:set_option(MODE, false)
    end
  end)
end

function M.processor.fini(env)
  if env.commit_conn then env.commit_conn:disconnect() end
  if env.option_conn then
    env.option_conn:disconnect()
  end

  if env.update_conn then
    env.update_conn:disconnect()
  end
end

function M.processor.func(key, env)
  local ctx = env.engine.context
  -- 输入任意按键后，不再将下一次模式切换算作双击。
  if not key:release() then env.english_tap_time = nil end

  -- 中文模式完全使用原生逻辑
  if not active(ctx)
    or key:release()
    or key:ctrl()
    or key:alt()
    or key:super() then
    return 2
  end

  local code = key.keycode

  -- 保留输入的真实大小写
  if (code >= 65 and code <= 90)
    or (code >= 97 and code <= 122) then

    local ch = string.char(code)

    if key:shift() then
      ch = ch:upper()
    end

    if ctx:push_input(ch) then
      return 1
    end
  end

  return 2
end

-- 英文独立分段
function M.segmentor(segmentation, env)
  if not active(env.engine.context) then
    return true
  end

  local input = segmentation.input

  if segmentation:get_current_start_position() == 0
    and input:match('^[A-Za-z]+$') then

    local seg = Segment(0, #input)
    seg.tags = Set({TAG})

    segmentation:add_segment(seg)
    return false
  end

  return true
end

-- 英文候选生成
M.translator = {}

function M.translator.func(input, seg, env)
  if not active(env.engine.context)
    or not seg:has_tag(TAG)
    or input == '' then
    return
  end

  local function candidate(text, quality)
    local cand = Candidate(
      TAG, seg.start, seg._end, text, ''
    )

    cand.preedit = input
    cand.quality = quality

    return cand
  end

  -- 首选始终保留原始大小写
  yield(candidate(input, 1000))

  -- 延迟加载英文词库
  if env.mem == nil then
    local ok, mem = pcall(function()
      return Memory(env.engine, Schema('melt_eng'))
    end)

    env.mem = ok and mem or false
  end

  if not env.mem then return end

  local lower = input:lower()

  local ok, words = pcall(function()
    local result = {}

    if env.mem:dict_lookup(lower, true, 16) then
      for entry in env.mem:iter_dict() do
        result[#result + 1] = entry.text

        if #result >= 16 then
          break
        end
      end
    end

    return result
  end)

  if not ok then return end

  local seen = {[input] = true}

  for _, word in ipairs(words) do
    if word:match('^[A-Za-z]+$')
      and word:lower():sub(1, #input) == lower then

      local text =
        input .. word:sub(#input + 1):lower()

      if not seen[text] then
        seen[text] = true
        yield(candidate(text, 10))
      end
    end
  end
end

function M.translator.fini(env)
  if env.mem then
    env.mem:disconnect()
  end
end

-- 英文模式过滤其他候选
M.filter = {
  tags_match = function(seg, env)
    return seg:has_tag(TAG)
  end,

  func = function(translation, env)
    for cand in translation:iter() do
      if not active(env.engine.context)
        or cand.type == TAG then
        yield(cand)
      end
    end
  end,
}

return M
