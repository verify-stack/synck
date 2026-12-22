-- put everything in one script! (trademarked)
-- by mike
-- v2026.1222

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
local aeslua = require("aeslua")
local base64 = require("base64")

local parser = argparse("synck", "Sync lua files to ROBLOX studio.")
parser:command_target("command")
local serveCommand = parser:command("serve", "Serve a project.")
serveCommand:argument("project", "Location of project.json.")
local newProjectCommand = parser:command("new:project", "Create a new project.")
local arguments = parser:parse()

local data = {}
local configuration = {}

local compress = function(x)
    return LibDeflate:EncodeForPrint(LibDeflate:CompressDeflate(x))
    --return x
end
local encrypt = function(x)
    if configuration.encryption.enabled == false then
        return x
    end

    return base64.encode(aeslua.encrypt(configuration.encryption.password, x, 32))
end
local getBaseDirectory = function()
    local directory, _ = path.splitpath(arguments.project)
    local useLocalDirectory = directory == ""
    directory = useLocalDirectory and path.currentdir() or directory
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
        assert(configuration.map["empty"]:sub(#configuration.map["empty"], #configuration.map["empty"]) ~= "/", "maps cannot have trailing slashes (at empty)")
        return configuration.map["empty"]
    end
    segments = mysplit(directory, "\\")
    if #segments == 0 then
        print("debug: using / instead of \\")
        segments = mysplit(directory, "/")
    end
    local result = ""
    for _, segment in pairs(segments) do
        local mappedSegment = configuration.map[segment]
        if mappedSegment then
            assert(mappedSegment:sub(#mappedSegment, #mappedSegment) ~= "/", "maps cannot have trailing slashes")
            result = result .. mappedSegment .. "/"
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
    local startTime = os.clock()
    for _, tool in pairs(configuration.tools) do
        tool = tool:gsub("%[source%]", configuration.source)
        os.execute(tool)
    end

    local files = getAllFiles()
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

    print("synced scripts at " .. os.date() .. ", took " .. tostring(os.clock() - startTime) .. "s")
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
    if not ensureStructure(configuration, {"tools", "source", "map", "encryption"}) then
        print("fatal: project.json does not have proper fields")
        return
    end
    if not ensureStructure(configuration.encryption, {"enabled", "password"}) then
        print("fatal: project.json does not have proper fields for encryption")
        return
    end
    if not configuration.map.empty then
        print("fatal: your empty map in project.json does not exist. try setting the field empty to Workspace")
        return
    end

    return true
end

local function serve()
    if not getConfiguration() then
        return
    end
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
                if not getConfiguration() then
                    response:statusCode(500)
                        :addHeader("Content-Type", "application/json")
                        :write(encrypt(compress(lunajson.encode({}))))
                    return
                end
                local success, message = pcall(updateScripts)
                if not success then
                    print("error: unable to serve data due to " .. message)
                    data = {}
                end
                response:statusCode(200)
                        :addHeader("Content-Type", "application/json")
                        :write(encrypt(compress(lunajson.encode(data))))
            end,
        },

        ["/stats"] = {
            GET = function(request, response)
                if not getConfiguration() then -- DRYYYYYYYYYYYYYYYYYYYYYYYYYYYYY HELP MEEE
                    response:statusCode(500)
                        :addHeader("Content-Type", "application/json")
                        :write(encrypt(compress(lunajson.encode({}))))
                    return
                end
                response:statusCode(200)
                    :addHeader("Content-Type", "application/json")
                    :write(lunajson.encode({
                        version = "v2026.1222-patch1",
                        started = started,
                        encryption = configuration.encryption.enabled,
                        sample = encrypt("true")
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

    print("press CTRL+C two times to quit")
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

local function newProject()
    local file = io.open("project.json", "w")
    if not file then
        print("fatal: unable to make project due to project.json failing to open")
    end
    file:write(lunajson.encode({
        map = {
            Server = "ServerScriptService",
            empty = "Workspace"
        },
        source = "src",
        tools = {""},
        encryption = {
            enabled = false,
            password = ""
        }
    }))
    file:close()

    local success, message = path.mkdir("src")
    if not success then
        print("fatal: unable to make project (src folder) due to " .. message)
        return
    end
    success, message = path.mkdir("src/Server")
    if not success then
        print("fatal: unable to make project (src/Server folder) due to " .. message)
        return
    end
    file = io.open("src/Server/Hello.lua", "w")
    if not file then
        print("fatal: unable to make project due to Hello.lua example failing to open")
        return
    end
    file:write("print(\"Hello synck!\")")
    file:close()

    print("successfully created the project! to serve, run \"synck serve project.json\"")
end

if arguments.serve then
    serve()
elseif arguments["new:project"] then
    newProject()
end