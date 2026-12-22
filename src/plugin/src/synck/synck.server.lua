-- synck, synck your projects!
-- CLEAN THIS CODE UP PLEASE
-- by mike
-- v2026.1222

local HttpService = game:GetService("HttpService")

local aeslua = require(script.Parent:WaitForChild("aeslua"))
local base64 = require(script.Parent:WaitForChild("base64"))
local LibDeflate = require(script.Parent:WaitForChild("LibDeflate"))

local toolbar = plugin:CreateToolbar("synck")
local connect = toolbar:CreateButton("synck", "Connect/disconnect to a synck server.", "http://hexagon.pw/Thumbs/Asset.ashx?assetId=118860", "synck")
local disconnect = false
local version = "v2026.1222-patch1"
local baseURL = "http://localhost:80"
local password = ""
local syncEvery = 1
local connected = false
local stats = nil
local scriptPool = {}
local originalPrint = print
local print = function(...)
    originalPrint("synck | " .. ...)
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

local function handshake()
    stats = HttpService:JSONDecode(HttpService:GetAsync(baseURL .. "/stats", true))
    assert(stats.version == version, "synck | hosted server version is " .. stats.version .. ", this client is " .. version .. ". please update your client.")
    if stats.encryption then
        assert(aeslua.decrypt(password, base64.decode(stats.sample), 32) == "true", "synck | unable to connect to encrypted server because decrypted sample is not what was expected. try changing your password.")
    end
end

local function decodePath(path, name)
    assert(path:sub(#path, #path) ~= "/", "synck | not decoding path " .. path .. " for " .. path .. " because there is a trailing slash at the end")
    local segments = mysplit(path, "/")
    local selection = game
    for _, segment in ipairs(segments) do
        if selection == game then -- i know i could do this in the assert but i'm too lazy to think
            assert(selection:FindFirstChild(segment), "synck | cannot decode path for " .. name .. " because path is invalid. the segment " .. segment .. " does not exist. path: " .. path)
        elseif not selection:FindFirstChild(segment) then
            Instance.new("Folder", selection).Name = segment
        end
        selection = selection[segment]
    end

    return selection
end

local function createGUI(callback)
    local synckGUI = Instance.new("ScreenGui")
    synckGUI.Name = "SynckGUI"

    local container = Instance.new("Frame")
    container.Name = "Container"
    container.BackgroundColor3 = Color3.new(1, 1, 1)
    container.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    container.ClipsDescendants = true
    container.Position = UDim2.new(0.5, -200, 0.5, -113)
    container.Size = UDim2.new(0, 400, 0, 215)
    container.Style = Enum.FrameStyle.RobloxRound

    local header = Instance.new("TextLabel")
    header.Name = "Header"
    header.BackgroundColor3 = Color3.new(1, 1, 1)
    header.BackgroundTransparency = 1
    header.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    header.Font = Enum.Font.ArialBold
    header.Size = UDim2.new(0, 95, 0, 0)
    header.Text = "synck @"
    header.TextColor3 = Color3.new(1, 1, 1)
    header.FontSize = Enum.FontSize.Size36
    header.TextXAlignment = Enum.TextXAlignment.Left
    header.TextYAlignment = Enum.TextYAlignment.Top
    header.Parent = container

    local connect = Instance.new("TextButton")
    connect.Name = "Connect"
    connect.BackgroundColor3 = Color3.new(1, 1, 1)
    connect.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    connect.Font = Enum.Font.ArialBold
    connect.Position = UDim2.new(0.5, -100, 1, -50)
    connect.Size = UDim2.new(0, 100, 0, 50)
    connect.Style = Enum.ButtonStyle.RobloxButtonDefault
    connect.Text = "Connect"
    connect.TextColor3 = Color3.new(1, 1, 1)
    connect.FontSize = Enum.FontSize.Size18
    connect.Parent = container

    local cancel = Instance.new("TextButton")
    cancel.Name = "Cancel"
    cancel.BackgroundColor3 = Color3.new(1, 1, 1)
    cancel.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    cancel.Font = Enum.Font.ArialBold
    cancel.Position = UDim2.new(0.5, 0, 1, -50)
    cancel.Size = UDim2.new(0, 100, 0, 50)
    cancel.Style = Enum.ButtonStyle.RobloxButton
    cancel.Text = "Cancel"
    cancel.TextColor3 = Color3.new(1, 1, 1)
    cancel.FontSize = Enum.FontSize.Size18
    cancel.Parent = container

    local passwordBox = Instance.new("TextBox")
    passwordBox.Name = "PasswordBox"
    passwordBox.BackgroundColor3 = Color3.new(0.353, 0.353, 0.353)
    passwordBox.BorderColor3 = Color3.new(0.353, 0.353, 0.353)
    passwordBox.BorderSizePixel = 5
    passwordBox.ClearTextOnFocus = false
    passwordBox.Font = Enum.Font.Arial
    passwordBox.Position = UDim2.new(0, 110, 0, 110)
    passwordBox.Size = UDim2.new(0, 270, 0, 25)
    passwordBox.Text = "Encryption Password"
    passwordBox.TextColor3 = Color3.new(1, 1, 1)
    passwordBox.FontSize = Enum.FontSize.Size24
    passwordBox.TextWrapped = true
    passwordBox.TextXAlignment = Enum.TextXAlignment.Left
    passwordBox.Parent = container

    local syncEvery = Instance.new("TextLabel")
    syncEvery.Name = "SyncEvery"
    syncEvery.BackgroundColor3 = Color3.new(1, 1, 1)
    syncEvery.BackgroundTransparency = 1
    syncEvery.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    syncEvery.Font = Enum.Font.Arial
    syncEvery.Position = UDim2.new(0, 0, 0, 50)
    syncEvery.Size = UDim2.new(0, 95, 0, 0)
    syncEvery.Text = "Sync every"
    syncEvery.TextColor3 = Color3.new(1, 1, 1)
    syncEvery.FontSize = Enum.FontSize.Size24
    syncEvery.TextXAlignment = Enum.TextXAlignment.Left
    syncEvery.TextYAlignment = Enum.TextYAlignment.Top
    syncEvery.Parent = container

    local timerBox = Instance.new("TextBox")
    timerBox.Name = "TimerBox"
    timerBox.BackgroundColor3 = Color3.new(0.353, 0.353, 0.353)
    timerBox.BorderColor3 = Color3.new(0.353, 0.353, 0.353)
    timerBox.BorderSizePixel = 5
    timerBox.ClearTextOnFocus = false
    timerBox.Font = Enum.Font.Arial
    timerBox.Position = UDim2.new(0, 120, 0, 50)
    timerBox.Size = UDim2.new(0, 30, 0, 25)
    timerBox.Text = "1"
    timerBox.TextColor3 = Color3.new(1, 1, 1)
    timerBox.FontSize = Enum.FontSize.Size24
    timerBox.TextWrapped = true
    timerBox.Parent = container

    local seconds = Instance.new("TextLabel")
    seconds.Name = "Seconds"
    seconds.BackgroundColor3 = Color3.new(1, 1, 1)
    seconds.BackgroundTransparency = 1
    seconds.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    seconds.Font = Enum.Font.Arial
    seconds.Position = UDim2.new(0, 165, 0, 50)
    seconds.Size = UDim2.new(0, 115, 0, 0)
    seconds.Text = "seconds."
    seconds.TextColor3 = Color3.new(1, 1, 1)
    seconds.FontSize = Enum.FontSize.Size24
    seconds.TextXAlignment = Enum.TextXAlignment.Left
    seconds.TextYAlignment = Enum.TextYAlignment.Top
    seconds.Parent = container

    local warning = Instance.new("TextLabel")
    warning.Name = "Warning"
    warning.BackgroundColor3 = Color3.new(1, 1, 1)
    warning.BackgroundTransparency = 1
    warning.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    warning.Font = Enum.Font.Arial
    warning.Position = UDim2.new(0, 0, 0, 85)
    warning.Size = UDim2.new(0, 115, 0, 0)
    warning.Text = "Warning: seconds below 1 are known to cause crashes. Be safe."
    warning.TextColor3 = Color3.new(1, 1, 0)
    warning.FontSize = Enum.FontSize.Size14
    warning.TextXAlignment = Enum.TextXAlignment.Left
    warning.TextYAlignment = Enum.TextYAlignment.Top
    warning.Parent = container

    local hostBox = Instance.new("TextBox")
    hostBox.Name = "HostBox"
    hostBox.BackgroundColor3 = Color3.new(0.353, 0.353, 0.353)
    hostBox.BorderColor3 = Color3.new(0.353, 0.353, 0.353)
    hostBox.BorderSizePixel = 5
    hostBox.ClearTextOnFocus = false
    hostBox.Font = Enum.Font.Arial
    hostBox.Position = UDim2.new(0, 145, 0, 7)
    hostBox.Size = UDim2.new(0, 235, 0, 25)
    hostBox.Text = "localhost:80"
    hostBox.TextColor3 = Color3.new(1, 1, 1)
    hostBox.FontSize = Enum.FontSize.Size24
    hostBox.TextWrapped = true
    hostBox.TextXAlignment = Enum.TextXAlignment.Left
    hostBox.Parent = container

    local password2 = Instance.new("TextLabel")
    password2.Name = "Password"
    password2.BackgroundColor3 = Color3.new(1, 1, 1)
    password2.BackgroundTransparency = 1
    password2.BorderColor3 = Color3.new(0.106, 0.165, 0.208)
    password2.Font = Enum.Font.Arial
    password2.Position = UDim2.new(0, 0, 0, 110)
    password2.Size = UDim2.new(0, 95, 0, 0)
    password2.Text = "Password:"
    password2.TextColor3 = Color3.new(1, 1, 1)
    password2.FontSize = Enum.FontSize.Size24
    password2.TextXAlignment = Enum.TextXAlignment.Left
    password2.TextYAlignment = Enum.TextYAlignment.Top
    password2.Parent = container

    container.Parent = synckGUI
    connect.MouseButton1Click:connect(function()
        if not baseURL:sub(1, 7) == "http://" and not baseURL:sub(1, 8) == "https://" then
            baseURL = "http://" .. baseURL
        end
        synckGUI:Destroy()
        callback()
    end)
    cancel.MouseButton1Click:connect(function()
        synckGUI:Destroy()
    end)
    hostBox.Changed:connect(function()
        baseURL = hostBox.Text
    end)
    timerBox.Changed:connect(function()
        syncEvery = tonumber(timerBox.Text)
    end)
    passwordBox.Changed:connect(function()
        password = passwordBox.Text
    end)

    container.Parent = synckGUI
    synckGUI.Parent = game:GetService("CoreGui")

    return synckGUI
end

local function connectToServer()
    print("connecting to " .. baseURL)
    local success, message = pcall(function()
        if not pcall(function() HttpService:GetAsync(baseURL .. "/data", true) end) then
            print("trying to enable HttpService")
            local success, message = pcall(function()
                HttpService.HttpEnabled = true
            end)
            assert(success, "cannot run because unable to enable HttpService (" .. message .. ")")
        end
    end)
    if not success then
        warn(message .. ". try manually enabling HttpService in the command line by doing \"game:GetService('HttpService\').HttpEnabled = true\"")
    end
    handshake()
    print("connected!")

    while not disconnect do
        --print("syncing...")
        if disconnect then
            return
        end
        local data = HttpService:GetAsync(baseURL .. "/data", true)
        if stats.encryption then
            data = aeslua.decrypt(password, base64.decode(data), 32)
        end
        data = LibDeflate:DecompressDeflate(LibDeflate:DecodeForPrint(data))
        if data then
            local data = HttpService:JSONDecode(data)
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
        else
            warn("strange... no data was found")
        end
        wait(syncEvery)
    end
end

local function onClick()
    if not connected then
        if disconnect then
            disconnect = false
        end
        createGUI(function()
            local success, message = pcall(connectToServer)
            if not success then
                print("failed to open synck because of " .. message)
                connected = true
            end
        end)
    else
        print("disconnecting from synck...")
        disconnect = true
        print("disconnected")
    end
    connected = not connected
end

connect.Click:connect(onClick)