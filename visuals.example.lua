-- Explicit opt-in. This file shows UI + separate optional visual controller.
local BASE="https://raw.githubusercontent.com/Klua-svgrob/-/main/"
local UI=loadstring(game:HttpGet(BASE.."ui.lua"))()
local ui=UI:Create({Title="My client",Columns=3})
local render=ui:CreatePanel({Id="render",Title="Render"})

-- Delete or skip this block to use only the UI.
local Visuals=loadstring(game:HttpGet(BASE.."visuals.lua"))()
local visuals=Visuals:Attach(ui) -- all fifteen features start disabled
visuals:CreateControls(render) -- creates toggles; does not enable any feature

-- Choose features in Render, or explicitly enable them in your script:
-- visuals:SetEnabled("Watermark",true)
-- visuals:SetEnabled("ArrayList",true)
-- visuals:Configure("Watermark",{Label="My client"})
-- visuals:SetTarget(playerOrCharacter) -- supplied by your own script
-- visuals:SetEnabled("TargetHUD",true)
-- visuals:SetEnabled("Notifications",true)
-- visuals:Notify("Ready","Your text")
-- visuals:SetEnabled("Breadcrumbs",true)
-- visuals:Configure("Breadcrumbs",{Lifetime=5,Width=0.18,MaxLength=100})
-- visuals:SetViewTarget(otherPlayer) -- separate from the TargetHUD target
-- visuals:SetEnabled("RemoteView",true)
-- visuals:CycleViewTarget(1) -- or choose the next player from RemoteView settings
-- visuals:Destroy() -- visuals only; UI remains usable

ui:Finish()
return {UI=ui,Visuals=visuals}
