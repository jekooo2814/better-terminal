local filter=clink.promptfilter(1)
local e=string.char(27).."["
local arrow=""
local pink,yellow,blue,ink="224;103;120","255;238;144","66;161;245","28;34;50"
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
    return out..fg(last)..bg(blue)..arrow..fg(ink)..(failed and " $! " or " $ ")..e.."0m"..fg(blue)..arrow..e.."0m\n"..e.."36m● "..e.."92m>"..e.."0m ",false
end
local first=true
clink.onbeginedit(function()
    if not first then return end
    first=false
    if console.getwidth()<=54 then return end
    local dir=os.getenv("LOCALAPPDATA").."\\LainTerminal\\"
    local state=io.open(dir.."turn.txt","r")
    local nextid=1
    if state then
        if state:read("*a")=="1" then nextid=2 end
        state:close()
    end
    local f=io.open(dir.."view"..nextid..".ans","r")
    if not f then return end
    local data=f:read("*a")
    f:close()
    state=io.open(dir.."turn.txt","w")
    if state then state:write(tostring(nextid));state:close() end
    io.write(data)
end)