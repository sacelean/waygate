-- Verify all shipped languages have complete, nonempty translations.
local loadLocales=assert(loadfile("Locales.lua"))
local function get(locale)
    function GetLocale() return locale end
    local W={}
    loadLocales("Waygate",W)
    return W.L
end
local english=get("enUS")
local count=0
for key,value in pairs(english) do
    assert(type(value)=="string" and value:match("%S"),key)
    count=count+1
end
for _,locale in ipairs({"enUS","enGB","esES","esMX","deDE","frFR","itIT","ptBR","ruRU","koKR","zhCN","zhTW"}) do
    local L=get(locale)
    for key in pairs(english) do
        local value=rawget(L,key)
        assert(type(value)=="string" and value:match("%S"),locale.." missing "..key)
        if key=="HOME_COUNT" then
            assert(value:format(3):find("3",1,true),locale.." invalid count format")
        end
    end
    for key in pairs(L) do assert(rawget(english,key),locale.." extra "..key) end
end
for _,file in ipairs({"Core.lua","MapPanel.lua","MapPreview.lua","Equipment.lua","Discovery.lua","Data.lua","Inventory.lua"}) do
    local handle=assert(io.open(file,"r"))
    local source=handle:read("*a")
    handle:close()
    for key in source:gmatch("%f[%w]L%.([A-Z_]+)") do
        assert(rawget(english,key),file.." unknown literal "..key)
    end
end
assert(get("esMX").PREVIEW_LEARN==get("esES").PREVIEW_LEARN)
assert(get("enGB").SETTINGS==english.SETTINGS)
assert(get("unknown").SETTINGS==english.SETTINGS)
print(("Waygate locale tests passed: %d literals across 12 client locales"):format(count))
