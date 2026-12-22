cd src/cli
lua -lamalg main.lua --help
lua "C:\Program Files (x86)\Lua\5.1\lua\amalg.lua" -o bundle.lua -c -x -s main.lua pegasus.log
glue "C:\Program Files (x86)\Lua\5.1\srlua.exe" bundle.lua ../../synck.exe
cd ../..