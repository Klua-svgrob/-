-- Load only the UI. Replace the repository URL after uploading to GitHub.
local BASE="https://raw.githubusercontent.com/YOUR_NAME/YOUR_REPO/main/"
local UI=loadstring(game:HttpGet(BASE.."ui.lua"))()
local ui=UI:Create({Title="My client",Columns=6,Theme="水影蓝"})
local render=ui:CreatePanel({Id="render",Title="Render"})
local module=render:AddModule({Id="my-feature",Text="MyFeature",Default=false,
    Callback=function(enabled)
        print("MyFeature",enabled)
    end})
module:AddSlider({Text="Strength",Min=0,Max=100,Default=50,Callback=function(value) print(value) end})
module:AddToggle({Text="Extra option",Default=true})
ui:Finish()
-- This script does not download or create visuals.lua.
return ui
