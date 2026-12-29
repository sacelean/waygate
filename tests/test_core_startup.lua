-- Offline regression for the 0.2.x missing-map-tab failure.
-- Run from repository root: lua tests/test_core_startup.lua
local WG={entries={},attachCalls=0,scanScheduled=false}
WG.PrepareEntries=function() end
WG.AttachIntegration=function(self)
    self.attachCalls=self.attachCalls+1
end
WG.ScheduleDiscovery=function(self)
    self.scanScheduled=true
end
WorldMapFrame={
    HookScript=function(self,event,fn)
        assert(event=="OnShow")
        self.onShow=fn
    end
}
C_EventUtils={IsEventValid=function(name)
    return name~="NEW_TOY_ADDED" and name~="TRADE_SKILL_LIST_UPDATE"
end}
local handler
function CreateFrame()
    local frame={}
    function frame:RegisterEvent(name)
        if name=="NEW_TOY_ADDED" or name=="TRADE_SKILL_LIST_UPDATE" then
            error("Unsupported event registered: "..name)
        end
    end
    function frame:SetScript(name,fn)
        if name=="OnEvent" then handler=fn end
    end
    return frame
end
assert(loadfile("Core.lua"))("Waygate",WG)
assert(type(handler)=="function","startup event handler")
WaygateDB={previewWaypoint=true,previewMapIcon=false,previewDirectRight=true}
handler(nil,"ADDON_LOADED","Waygate")
assert(WG.db.previewWaypoint==nil and WG.db.previewMapIcon==false and WG.db.previewDirectRight==true)
assert(WG.db and WG.attachCalls==1,"map tab must attach on startup")
assert(WG.scanScheduled,"discovery should start AFTER map tab attachment")
assert(type(WorldMapFrame.onShow)=="function","map must be hooked")
WorldMapFrame.onShow()
assert(WG.attachCalls==2,"map opening must attach tab even after lazy loading")
print("Waygate startup tests passed")
