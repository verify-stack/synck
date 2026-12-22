-- synck, synck your projects!
-- CLEAN THIS CODE UP PLEASE
-- by mike
-- v2026.1221

local HttpService = game:GetService("HttpService")

local toolbar = plugin:CreateToolbar("synck")
local connect = toolbar:CreateButton("synck", "Connect/disconnect to a synck server.", "http://hexagon.pw/Thumbs/Asset.ashx?assetId=118860", "synck")
local disconnect = false
local version = "v2026.1222"
local baseURL = "http://localhost:80"
local connected = false
local scriptPool = {}
local originalPrint = print
local print = function(...)
    originalPrint("synck |" .. ...)
end

function mysplit(inputstr, sep) -- https://stackoverflow.com/a/7615129
    if sep == nil then
        sep = "%s"
    end
    local t = {}
    for str in string.gmatch(inputstr, "([^"..sep.."]+)") do
        table.insert(t, str)
    end
    return t
end

local function decodePath(path, name)
    local segments = mysplit(path, "/")
    local selection = game
    for _, name in ipairs(segments) do
        if selection == game then -- i know i could do this in the assert but i'm too lazy to think
            assert(selection:FindFirstChild(name), "cannot decode path for " .. name .. " because path is invalid. path: " .. path)
        elseif not selection:FindFirstChild(name) then
            Instance.new("Folder", selection).Name = name
        end
        selection = selection[name]
    end

    return selection
end

local function connectToServer()
    print("connecting to " .. baseURL)
    local success, message = pcall(function()
        if not HttpService.HttpEnabled then
            print("trying to enable HttpService")
            local success, message = pcall(function()
                HttpService.HttpEnabled = true
            end)
            assert(success, "synck | cannot run because unable to enable HttpService (" .. message .. "). try manually enabling HttpService in the command line by doing \"game:GetService('HttpService\').HttpEnabled = true\"")
        end
    end)
    if not success then
        warn("synck | failed to check if HttpService was enabled due to " .. message .. ". try manually enabling HttpService in the command line by doing \"game:GetService('HttpService\').HttpEnabled = true\"")
    end
    local stats = HttpService:JSONDecode(HttpService:GetAsync(baseURL .. "/stats", true))
    assert(stats.version == version, "synck | hosted server version is " .. stats.version .. ", this client is " .. version .. ". please update your client.")
    print("connected!")

    while not disconnect do
        wait(1)
        --print("syncing...")
        local data = HttpService:JSONDecode(HttpService:GetAsync(baseURL .. "/data", true))
        local foundScripts = {}
        for _, scriptData in pairs(data) do
            local scriptPoolName = scriptData.path .. "/" .. scriptData.name
            if not scriptPool[scriptPoolName] then
                scriptPool[scriptPoolName] = Instance.new(scriptData.type)
                scriptPool[scriptPoolName].Name = scriptData.name
                scriptPool[scriptPoolName].Parent = decodePath(scriptData.path, scriptPoolName)
            end
            scriptPool[scriptPoolName].Source = scriptData.source
            foundScripts[scriptPoolName] = true
        end
        for name, instance in pairs(scriptPool) do
            if not foundScripts[name] then
                instance:Destroy()
            end
        end
    end
end

local function onClick()
    if not connected then
        connected = true
        connectToServer()
    else
        print("disconnecting from synck...")
        disconnect = true
        wait()
        disconnect = false
        print("disconnected")
    end
    connected = not connected
end

connect.Click:connect(onClick)