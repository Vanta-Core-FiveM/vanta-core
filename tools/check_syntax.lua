-- Syntax-checks FiveM (CfxLua) files with a stock Lua 5.4 interpreter.
-- CfxLua adds backtick hashes (`MODEL_NAME`), compound assignment (+= -= *= /=) and safe navigation
-- (a?.b, a?[1]), which stock Lua rejects, so they are rewritten to plain Lua with the same shape
-- before compiling.
-- Compile only: nothing in the checked files is executed.
--
-- Usage: lua tools/check_syntax.lua $(git ls-files '*.lua' ':!tools')
-- Exits with status 1 if any file fails. Don't pass this file itself: its strings contain
-- backticks, which the rewrite below would mangle (check it with `luac -p` instead).

local function toPlainLua(src)
    src = src:gsub('`[^`\n]*`', '0')                       -- `HASH` -> 0
    src = src:gsub('([%+%-])=([^=])', '= 0 %1%2')            -- a += b -> a = 0 + b
    src = src:gsub('([%*/])=([^=])', '= 1 %1%2')             -- a *= b -> a = 1 * b
    src = src:gsub('%?([%.%[])', '%1')                       -- a?.b -> a.b, a?[1] -> a[1]
    return src
end

local failed = 0
for i = 1, #arg do
    local path = arg[i]
    local file, openErr = io.open(path, 'rb')
    if not file then
        print('ERROR ' .. openErr)
        failed = failed + 1
    else
        local src = file:read('a')
        file:close()
        local ok, err = load(toPlainLua(src), '@' .. path, 't')
        if not ok then
            print('FAIL  ' .. err)
            failed = failed + 1
        end
    end
end

print(('%d file(s) checked, %d failed'):format(#arg, failed))
os.exit(failed == 0 and 0 or 1)
