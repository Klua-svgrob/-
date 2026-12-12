-- Export actual GUI properties from the native mock for a labelled layout preview.
camera.ViewportSize=vec(1440,900)
local preview=demo(Library)
local nodes={}
local function quote(value)
    return '"'..tostring(value):gsub('[%z\1-\31\\"]',function(c)
        if c=='"' then return '\\"' end
        if c=='\\' then return '\\\\' end
        return string.format('\\u%04x',string.byte(c))
    end)..'"'
end
local function encode(value)
    local kind=type(value)
    if kind=='string' then return quote(value) end
    if kind=='number' or kind=='boolean' then return tostring(value) end
    local out={}
    if #value>0 then for _,v in ipairs(value) do out[#out+1]=encode(v) end; return '['..table.concat(out,',')..']' end
    for key,v in pairs(value) do out[#out+1]=quote(key)..':'..encode(v) end
    return '{'..table.concat(out,',')..'}'
end
local function color(value) return value and {value.R,value.G,value.B} or {0,0,0} end
local function visit(object,parentX,parentY,parentW,parentH)
    local x,y,w,h=parentX,parentY,parentW,parentH
    local data=rawget(object,'_data')
    if object:IsA('GuiObject') then
        if object.Visible==false then return end
        local size,position=object.Size,object.Position
        local anchor=object.AnchorPoint or vec(0,0)
        w=parentW*size.X.Scale+size.X.Offset; h=parentH*size.Y.Scale+size.Y.Offset
        x=parentX+parentW*position.X.Scale+position.X.Offset-w*anchor.X
        y=parentY+parentH*position.Y.Scale+position.Y.Offset-h*anchor.Y
        local radius,stroke,strokeColor=0,0,nil
        for _,child in ipairs(object:GetChildren()) do
            if child.ClassName=='UICorner' then radius=child.CornerRadius.Offset end
            if child.ClassName=='UIStroke' then stroke=child.Thickness; strokeColor=color(child.Color) end
        end
        local node={x=x,y=y,w=w,h=h,opacity=1-(object.BackgroundTransparency or 0),background=color(object.BackgroundColor3),radius=radius}
        if strokeColor then node.stroke=stroke; node.strokeColor=strokeColor end
        if data.Text and #data.Text>0 then
            node.text=data.Text; node.size=data.TextSize or 12; node.textColor=color(data.TextColor3)
            node.bold=data.Font==Enum.Font.SourceSansBold
            node.align=data.TextXAlignment==Enum.TextXAlignment.Left and 'left' or (data.TextXAlignment==Enum.TextXAlignment.Right and 'right' or 'center')
        end
        if w>0 and h>0 then nodes[#nodes+1]=node end
    end
    local children=object:GetChildren()
    local order={}; for i,child in ipairs(children) do order[child]=i end
    table.sort(children,function(a,b) local az,bz=rawget(a,'_data').ZIndex or 1,rawget(b,'_data').ZIndex or 1; return az<bz or az==bz and order[a]<order[b] end)
    for _,child in ipairs(children) do
        if child:IsA('GuiObject') then visit(child,x,y,w,h) end
    end
end
visit(preview.ScreenGui,0,0,1440,900)
print('PREVIEW\t'..encode({width=1440,height=900,nodes=nodes}))
preview:Destroy()
