local filter = clink.promptfilter(1)
local e = string.char(27) .. "["
local arrow = ""
local cap = ""
local branchIcon = ""

local palettePath = (os.getenv("LOCALAPPDATA") or ".") .. "\\LainTerminal\\palette.lua"

local function fallbackPalette()
    return {
        prompt = {
            user = "207;170;255", userText = "28;34;50",
            branch = "255;238;144", branchText = "28;34;50",
            path = "47;110;117", pathText = "232;255;252",
            status = "106;54;166", statusText = "255;249;255",
            clock = "58;47;85", clockText = "232;223;255",
            fail = "199;67;107", failText = "255;255;255",
            mark = "114;247;218", cursor = "139;233;181"
        },
        card = {
            name = "232;206;255", label = "122;221;206",
            text = "224;229;231", dim = "134;151;160", art = "19;13;27"
        },
        options = {
            showUser = true, showBranch = true, showPath = false,
            showClock = false, showStatus = true, showBanner = true,
            welcomeShowLain = true, welcomeShowStats = true,
            welcomeShowClock = true, welcomeShowDate = true,
            welcomeArtFile = "", pathStyle = "leaf"
        }
    }
end

local function loadPalette()
    local ok, data = pcall(dofile, palettePath)
    if ok and type(data) == "table" and type(data.prompt) == "table" and type(data.options) == "table" then
        return data
    end
    return fallbackPalette()
end

local function fg(s) return e .. "38;2;" .. s .. "m" end
local function bg(s) return e .. "48;2;" .. s .. "m" end

local function pathLabel(style)
    local cwd = os.getcwd()
    if not cwd or cwd == "" then return "?" end
    local home = os.getenv("USERPROFILE")
    if style == "full" then
        if home and cwd:lower() == home:lower() then return "~" end
        if home then
            local prefix = home:lower() .. "\\"
            if cwd:lower():sub(1, #prefix) == prefix then
                return "~/" .. cwd:sub(#prefix + 1):gsub("\\", "/")
            end
        end
        return (cwd:gsub("\\", "/"))
    end
    if home and cwd:lower() == home:lower() then return "~" end
    local leaf = cwd:match("([^\\/]+)[\\/]*$")
    if leaf then return leaf end
    return cwd
end

function filter:filter(prompt)
    local data = loadPalette()
    local p = data.prompt
    local o = data.options
    local failed = os.geterrorlevel() ~= 0
    local branch = git.getbranch(nil, true)

    local segments = {}
    if o.showUser then
        segments[#segments + 1] = { bg = p.user, fg = p.userText, text = os.getenv("USERNAME") or "user" }
    end
    if o.showBranch and branch and branch ~= "" then
        segments[#segments + 1] = { bg = p.branch, fg = p.branchText, text = branchIcon .. " " .. branch }
    end
    if o.showPath then
        segments[#segments + 1] = { bg = p.path, fg = p.pathText, text = pathLabel(o.pathStyle) }
    end
    if o.showClock then
        segments[#segments + 1] = { bg = p.clock, fg = p.clockText, text = os.date("%H:%M") }
    end
    if o.showStatus then
        if failed then
            segments[#segments + 1] = { bg = p.fail, fg = p.failText, text = "$!" }
        else
            segments[#segments + 1] = { bg = p.status, fg = p.statusText, text = "$" }
        end
    end

    local out = e .. "0m"
    if #segments > 0 then
        local first = segments[1]
        out = out .. fg(first.bg) .. cap .. bg(first.bg) .. fg(first.fg) .. " " .. first.text .. " "
        local prev = first.bg
        for i = 2, #segments do
            local s = segments[i]
            out = out .. fg(prev) .. bg(s.bg) .. arrow .. fg(s.fg) .. " " .. s.text .. " "
            prev = s.bg
        end
        out = out .. e .. "0m" .. fg(prev) .. arrow .. e .. "0m"
    end
    return out .. "\n" .. fg(p.mark) .. "● " .. fg(p.cursor) .. ">" .. e .. "0m ", false
end

local weekdays = { "Sunday", "Monday", "Tuesday", "Wednesday", "Thursday", "Friday", "Saturday" }
local months = { "January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December" }

local function formatDate()
    local t = os.date("*t")
    return string.format("%s, %02d %s %04d", weekdays[t.wday], t.day, months[t.month], t.year)
end

local function readFile(path)
    if not path or path == "" then return nil end
    local f = io.open(path, "rb")
    if not f then return nil end
    local data = f:read("*a")
    f:close()
    return data
end

local first = true
clink.onbeginedit(function()
    if not first then return end
    first = false
    local data = loadPalette()
    local o = data.options
    if not o.showBanner then return end
    if console.getwidth() < 74 or console.getheight() < 23 then return end

    local root = (os.getenv("LOCALAPPDATA") or ".") .. "\\LainTerminal\\"
    local out = ""

    if o.welcomeArtFile and o.welcomeArtFile ~= "" then
        local art = readFile(o.welcomeArtFile)
        if art then
            out = out .. art
            if art:sub(-1) ~= "\n" then out = out .. "\n" end
        end
    end

    local cardFile = nil
    if o.welcomeShowLain ~= false then
        cardFile = root .. "CMD.ans"
    elseif o.welcomeShowStats ~= false then
        cardFile = root .. "stats.ans"
    end
    if cardFile then
        local card = readFile(cardFile)
        if card then
            out = out .. card
            if card:sub(-1) ~= "\n" then out = out .. "\n" end
        end
    end

    if o.welcomeShowClock or o.welcomeShowDate then
        local card = data.card or {}
        local line = "  "
        local has = false
        if o.welcomeShowClock then
            line = line .. fg(card.name or "232;206;255") .. os.date("%H:%M")
            has = true
        end
        if o.welcomeShowDate then
            if has then line = line .. "  " end
            line = line .. fg(card.dim or "134;151;160") .. formatDate()
            has = true
        end
        if has then out = out .. line .. e .. "0m\n" end
    end

    if out ~= "" then io.write(out) end
end)
