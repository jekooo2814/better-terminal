local filter=clink.promptfilter(1)
local e=string.char(27).."["
local arrow=""
local pink,yellow,blue,ink="207;170;255","255;238;144","106;54;166","28;34;50"
local function fg(s) return e.."38;2;"..s.."m" end
local function bg(s) return e.."48;2;"..s.."m" end
function filter:filter(prompt)
    local failed=os.geterrorlevel()~=0
    local branch=git.getbranch(nil,true)
    local out=e.."0m"..fg(pink)..""..bg(pink)..fg(ink).." "..os.getenv("USERNAME").." "
    local last=pink
    if branch and branch~="" then
        out=out..fg(pink)..bg(yellow)..arrow..fg(ink).."  "..branch.." "
        last=yellow
    end
    return out..fg(last)..bg(blue)..arrow..fg("255;249;255")..(failed and " $! " or " $ ")..e.."0m"..fg(blue)..arrow..e.."0m\n"..e.."36m● "..e.."92m>"..e.."0m ",false
end

local first=true
clink.onbeginedit(function()
    if not first then return end
    first=false
    if console.getwidth()<74 or console.getheight()<23 then return end
    local f=io.open(os.getenv("LOCALAPPDATA").."\\LainTerminal\\CMD.ans","r")
    if f then
        local data=f:read("*a")
        f:close()
        io.write(data)
    end
end)