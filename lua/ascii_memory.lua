-- 鼠须管切窗口 / 标签会销毁再新建会话，新会话默认中文：记住最后一次中英状态，新会话沿用
-- 状态存在模块里，librime-lua 各会话共用一个 Lua 环境，所以跨会话有效（重新部署后清零）
-- Rex 按标签分开记：squirrel.custom.yaml 给 Rex 开 rex_tab（会话建好后才设，所以在通知里处理），
-- 当前标签编号由 ~/sys-cfg/.config/rex/active-window.lua 写进 ~/Library/Caches/rex-active-window
local M = { last = nil, tabs = {} }
local tab_file = os.getenv('HOME') .. '/Library/Caches/rex-active-window'

local function current_tab()
    local f = io.open(tab_file)
    if not f then return nil end
    local id = f:read('l')
    f:close()
    if id ~= nil and id ~= '' then return id end
end

function M.init(env)
    local context = env.engine.context
    if M.last ~= nil then context:set_option('ascii_mode', M.last) end
    env.conn = context.option_update_notifier:connect(function(ctx, name)
        if name == 'rex_tab' and ctx:get_option('rex_tab') then
            -- 文件可能还没更新到新标签（时序无保证），所以这里只恢复、不写记录
            local saved = M.tabs[current_tab() or '']
            if saved ~= nil and saved ~= ctx:get_option('ascii_mode') then
                env.restoring = true
                ctx:set_option('ascii_mode', saved)
                env.restoring = false
            end
        elseif name == 'ascii_mode' then
            M.last = ctx:get_option('ascii_mode')
            -- 按 Shift 时人已在当前标签，此刻重读文件才可靠
            local tab = not env.restoring and ctx:get_option('rex_tab') and current_tab()
            if tab then M.tabs[tab] = M.last end
        end
    end)
end

function M.fini(env)
    env.conn:disconnect()
end

function M.func()
    return 2 -- kNoop
end

return M
