-- Get the folder where synck.exe (or main.lua) is located
local exe_dir = (arg[0] or ""):match("^(.*[\\/])") or ".\\"

-- Tell Lua to always search the executable's own folder for .dll files
package.cpath = exe_dir .. "?.dll;" .. exe_dir .. "?51.dll;" .. package.cpath
package.path  = exe_dir .. "?.lua;" .. exe_dir .. "?\\init.lua;" .. package.path

local argparse = require("argparse")
local pegasus = require("pegasus.init")
local router = require("pegasus.plugins.router")
local pegasusHandler = require("pegasus.handler")
local lunajson = require("lunajson")
local LibDeflate = require("LibDeflate")
local dir = require("pl.dir")
local app = require("pl.app")
local path = require("pl.path")
local socket = require("socket")

local parser = argparse("synck", "Sync lua files to ROBLOX studio.")
parser:command_target("command")
local serveCommand = parser:command("serve", "Serve a project.")
serveCommand:argument("project", "Location of project.json.")
local arguments = parser:parse()

local data = {}
local configuration = {}

local compress = function(x)
    --return LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(x))
    return x
end
local getBaseDirectory = function()
    local directory, _ = path.splitpath(arguments.project)
    local useLocalDirectory = directory == ""
    directory = useLocalDirectory == "" and path.currentdir() or directory
    directory = directory .. "/" .. configuration.source
    if not useLocalDirectory then
        directory = path.normpath(path.join(path.currentdir(), directory))
    end

    return directory
end
local getAllFiles = function()
    return dir.getallfiles(getBaseDirectory(), "*.lua")
end
local getScriptType = function(pathToFile)
    local _, name = path.splitpath(pathToFile)
    if name == "" then
        return "Script"
    end
    local name, extension = name:match("^([^%.]+)(%..+)$")
    if extension == ".client.lua" then
        return "LocalScript", name
    elseif extension == ".server.lua" then
        return "Script", name
    end
    
    return "ModuleScript", name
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
local getScriptPath = function(pathToFile)
    local directory, _ = path.splitpath(pathToFile)
    directory = directory:gsub("" .. getBaseDirectory() .. "", "", 1)
    if directory == "" then
        return configuration.map["Empty"]
    end
    segments = mysplit(directory, "\\")
    if #segments == 0 then
        print("debug: using / instead of \\")
        segments = mysplit(directory, "/")
    end
    local result = ""
    for _, segment in pairs(segments) do
        if configuration.map[segment] then
            result = result .. configuration.map[segment] .. "/"
        else
            result = result .. segment .. "/"
        end
    end
    
    return result:sub(1, #result - 1)
end
local ensureStructure = function(tbl, fields)
    local counter = 0
    for name, _ in pairs(tbl) do
        counter = counter + 1    
    end

    return counter == #fields
end

local function updateScripts()
    local files = getAllFiles()
    local startTime = os.clock()
    data = {}
    for _, fileName in pairs(files) do
        -- print("syncing " .. fileName)
        local file, scriptType, name = io.open(fileName, "r"), getScriptType(fileName)
        table.insert(data, {
            type = scriptType,
            name = name,
            source = file:read("*a"),
            path = getScriptPath(fileName)
        })
        file:close()
    end

    print("synced scripts, took " .. tostring(os.clock() - startTime) .. "s")
end

local function getConfiguration()
    if not path.exists(arguments.project) then
        print("fatal: synck requires a project.json to be linked to.")
        return
    end
    local file = io.open(arguments.project, "r")
    configuration = lunajson.decode(file:read("*a"))
    if not lunajson then
        print("fatal: project.json does not have json files.")
        return
    end
    file:close()
    if not ensureStructure(configuration, {"tools", "source", "map"}) then
        print("fatal: project.json does not have proper fields")
        return
    end
end

local function serve()
    getConfiguration()
    local started = os.time()
    local routes = {
        ["/"] = {
            GET = function(request, response)
                local file = io.open("index.html", "r")
                response:statusCode(200)
                        :addHeader("Content-Type", "text/html")
                        :write(file:read("*a"))
                file:close()
            end,
        },

        ["/data"] = {
            GET = function(request, response)
                getConfiguration()
                updateScripts()
                response:statusCode(200)
                        :addHeader("Content-Type", "application/json") -- octet-stream
                        :write(compress(lunajson.encode(data)))
            end,
        },

        ["/stats"] = {
            GET = function(request, response)
                response:statusCode(200)
                        :addHeader("Content-Type", "application/json")
                        :write(lunajson.encode({
                            version = "v2026.1221",
                            started = started,
                            encryption = "none"
                        }))
            end,
        }
    }
    local server = pegasus:new({
        port = 80,
        plugins = {
            router:new({
                prefix = "/",
                routes = routes,
            }),
        }
    })

    print("Press CTRL+C two times to quit.")
    local handler = pegasusHandler:new(function ()
        return false
    end, server.location, server.plugins, server.log) -- taken from pegasus
    local server = assert(socket.bind(server.host, server.port))
    local ip, port = server:getsockname()

    print('synck is up on ' .. ip .. ":".. port) -- needed in case no LuaLogging is available
    handler.log:info('synck is up on %s:%s', ip, port)

    while 1 do
        local client, errmsg = server:accept()
        if client then
            client:settimeout(server.timeout, 'b')
            handler:processRequest(server.port, client, server)
        else
            handler.log:error('Failed to accept connection: %s', errmsg)
        end
    end
end

if arguments.serve then
    serve()
end