-- 按目标选项识别官方快捷键，保留其余选词、翻页等绑定。
local M = {}
local disabled = {
  ascii_mode = true,
  ascii_punct = true,
  traditionalization = true,
  emoji = true,
  full_shape = true,
  search_single_char = true,
}

function M.init(env)
  env.blocked = {}
  local config = env.engine.schema.config
  local bindings = config:get_list("key_binder/bindings")
  if not bindings then return end
  for i = 0, bindings.size - 1 do
    local path = "key_binder/bindings/@" .. i
    local option = config:get_string(path .. "/toggle")
      or config:get_string(path .. "/set_option")
      or config:get_string(path .. "/unset_option")
    local accept = config:get_string(path .. "/accept")
    if disabled[option] and accept then
      local ok, event = pcall(KeyEvent, accept)
      if ok and event then env.blocked[event:repr()] = true end
    end
  end
end

function M.func(key, env)
  if env.blocked[key:repr()] then
    return 1 -- kAccepted：不再交给 key_binder 切换选项。
  end
  return 2 -- kNoop
end

return M
