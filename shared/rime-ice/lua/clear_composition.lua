-- 普通 Esc 一次取消全部尚未上屏的内容，包括已选中的预编辑片段。
local M = {}

function M.func(key, env)
  local ctx = env.engine.context
  if not key:release() and not key:ctrl() and not key:alt()
    and not key:super() and not key:shift()
    and key:repr() == 'Escape' and ctx:is_composing() then
    ctx:clear()
    return 1 -- kAccepted
  end
  return 2 -- kNoop
end

return M
