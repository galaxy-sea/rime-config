-- 仅旁观中文模式预编辑；不修改候选、按键或输入。
local M = {}
local function chinese(ctx)
  return not ctx:get_option('ascii_mode') and not ctx:get_option('programmer_english')
end
-- 按原始候选的词库来源判断，不以文字是否包含汉字代替来源。
local function from_chinese_dictionary(ctx, language)
  local selected = ctx:get_selected_candidate()
  if not selected then return false end
  local ok, result = pcall(function()
    local genuine_list = selected:get_genuines()
    if #genuine_list == 0 then return false end
    for _, cand in ipairs(genuine_list) do
      local phrase = cand:to_phrase()
      if not phrase or phrase.lang_name ~= language then return false end
    end
    return true
  end)
  return ok and result
end

local function hex(text)
  return (text:gsub('.', function(c) return string.format('%02x', string.byte(c)) end))
end
local function shell_quote(text)
  return "'" .. text:gsub("'", "'\\''") .. "'"
end
-- 暂存整段输入，提交后才能判断是否为回车直接上字母。
local function write(env, event, text)
  env.buffer[#env.buffer + 1] = { event, text, os.time() }
end
local function flush(env)
  if #env.buffer == 0 then return end
  if not env.path or env.path == '' then env.buffer = {}; return end
  -- 每段输入一个事务；十六进制 SQL 字面量避免文本及路径注入。
  local sql = {
    '.bail on', '.timeout 2000',
    'PRAGMA journal_mode=WAL;',
    'CREATE TABLE IF NOT EXISTS sessions (id INTEGER PRIMARY KEY, created_at INTEGER NOT NULL);',
    'CREATE TABLE IF NOT EXISTS events (id INTEGER PRIMARY KEY, session_id INTEGER NOT NULL REFERENCES sessions(id), timestamp INTEGER NOT NULL, event TEXT NOT NULL, input TEXT NOT NULL);',
    'CREATE INDEX IF NOT EXISTS events_session ON events(session_id, id);',
    'CREATE INDEX IF NOT EXISTS events_time ON events(timestamp);',
    'BEGIN IMMEDIATE;',
    'INSERT INTO sessions(created_at) VALUES (' .. env.buffer[1][3] .. ');',
  }
  for _, row in ipairs(env.buffer) do
    sql[#sql + 1] = "INSERT INTO events(session_id,timestamp,event,input) VALUES ((SELECT max(id) FROM sessions),"
      .. row[3] .. ",CAST(X'" .. hex(row[1]) .. "' AS TEXT),CAST(X'" .. hex(row[2]) .. "' AS TEXT));"
  end
  sql[#sql + 1] = 'COMMIT;'
  local ok, err = pcall(function()
    local pipe, message = io.popen('/usr/bin/sqlite3 ' .. shell_quote(env.path) .. ' > /dev/null', 'w')
    if not pipe then error(message or '无法启动 sqlite3') end
    local written, write_error = pipe:write(table.concat(sql, '\n') .. '\n')
    local closed = pipe:close()
    if not written or not closed then error(write_error or 'SQLite 写入失败') end
  end)
  if not ok then log.warning('[InputTree] ' .. tostring(err)) end
  env.buffer = {}
end

function M.init(env)
  env.path = env.engine.schema.config:get_string('input_tree/output_path')
  env.language = env.engine.schema.config:get_string('translator/dictionary') or 'rime_ice'
  env.last = ''
  env.buffer = {}
  local ctx = env.engine.context
  env.update = ctx.update_notifier:connect(function(c)
    if not chinese(c) then env.last = ''; env.buffer = {}; return end
    local text = c.input or ''
    if text == env.last then return end
    if text == '' then
      -- 没有中文词库候选提交的清空不计入统计。
      env.buffer = {}
    else
      local event = 'edit'
      if env.last == '' then event = 'start'
      elseif text:sub(1, #env.last) == env.last then event = 'append'
      elseif env.last:sub(1, #text) == text then event = 'delete' end
      write(env, event, text)
    end
    env.last = text
  end)
  env.commit = ctx.commit_notifier:connect(function(c)
    local text = c:get_commit_text() or ''
    local direct_letters = env.return_pending and text:match('^[A-Za-z]+$')
    if not chinese(c) or direct_letters
      or not from_chinese_dictionary(c, env.language) then
      env.buffer = {}
    else
      if env.last ~= '' then write(env, 'commit', env.last) end
      flush(env)
    end
    env.return_pending = false
    env.last = ''
  end)
end
function M.func(key, env)
  if not key:release() then
    local name = key:repr()
    env.return_pending = (name == 'Return' or name == 'KP_Enter')
      and not (key:ctrl() or key:alt() or key:super() or key:shift())
  end
  return 2
end
function M.fini(env)
  if env.update then env.update:disconnect() end
  if env.commit then env.commit:disconnect() end
end
return M
