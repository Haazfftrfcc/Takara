-- SaveManager.lua
local HttpService = game:GetService("HttpService")

local SaveManager = {
    Library = nil,
    Folder = "ObsidianLinoriaConfigs",
    Ignore = {
        ConfigName = true,
        ConfigList = true,
    }
}

function SaveManager:SetLibrary(lib)
    self.Library = lib
end

function SaveManager:SetFolder(folderName)
    self.Folder = folderName
    self:BuildFolderTree()
end

function SaveManager:BuildFolderTree()
    if makefolder and isfolder then
        if not isfolder(self.Folder) then
            pcall(makefolder, self.Folder)
        end
    end
end

function SaveManager:GetConfigList()
    self:BuildFolderTree()
    local list = {}
    if listfiles then
        local ok, files = pcall(listfiles, self.Folder)
        if ok and type(files) == "table" then
            for _, filePath in ipairs(files) do
                local fileName = filePath:match("([^/\\]+)%.json$")
                if fileName then
                    table.insert(list, fileName)
                end
            end
        end
    end
    if #list == 0 then
        table.insert(list, "default")
    end
    return list
end

function SaveManager:Save(name)
    if not name or name == "" then return false end
    self:BuildFolderTree()

    local data = { Objects = {} }
    for flag, option in pairs(self.Library.Options) do
        if not self.Ignore[flag] then
            if option.Type == "ColorPicker" then
                local c = option.Value
                data.Objects[flag] = {
                    Type = "ColorPicker",
                    R = math.floor(c.R * 255 + 0.5),
                    G = math.floor(c.G * 255 + 0.5),
                    B = math.floor(c.B * 255 + 0.5),
                }
            else
                data.Objects[flag] = {
                    Type = option.Type,
                    Value = option.Value
                }
            end
        end
    end

    if writefile then
        local encoded = HttpService:JSONEncode(data)
        pcall(writefile, self.Folder .. "/" .. name .. ".json", encoded)
        return true
    end
    return false
end

function SaveManager:Load(name)
    if not name or name == "" then return false end
    local path = self.Folder .. "/" .. name .. ".json"
    if not (isfile and readfile and isfile(path)) then return false end

    local ok, raw = pcall(readfile, path)
    if not ok then return false end

    local decodeOk, data = pcall(function()
        return HttpService:JSONDecode(raw)
    end)
    if not decodeOk or type(data) ~= "table" or not data.Objects then return false end

    for flag, item in pairs(data.Objects) do
        local option = self.Library.Options[flag]
        if option then
            if item.Type == "ColorPicker" then
                option:SetValue(Color3.fromRGB(item.R or 255, item.G or 255, item.B or 255))
            else
                option:SetValue(item.Value)
            end
        end
    end
    self.Library:UpdateColors()
    return true
end

function SaveManager:Delete(name)
    if not name or name == "" then return false end
    local path = self.Folder .. "/" .. name .. ".json"
    if isfile and delfile and isfile(path) then
        pcall(delfile, path)
        return true
    end
    return false
end

function SaveManager:BuildConfigSection(TargetTab)
    local lib = self.Library
    TargetTab = TargetTab or (lib and lib.SettingTab)
    if not lib or not TargetTab then return end

    local ConfigGroup = TargetTab:AddGroupbox("Configuration")

    local NameInput = ConfigGroup:AddInput("ConfigName", {
        Placeholder = "Config name...",
        Default = "default"
    })

    local ListDrop = ConfigGroup:AddDropdown("ConfigList", {
        Text = "Config List",
        Values = self:GetConfigList(),
        Default = "default",
        Callback = function(selected)
            NameInput:SetValue(selected)
        end
    })

    ConfigGroup:AddButton("Save Config", function()
        local targetName = lib.Flags["ConfigName"]
        if targetName == "" then targetName = lib.Flags["ConfigList"] end
        if self:Save(targetName) then
            ListDrop:SetValues(self:GetConfigList())
        end
    end)

    ConfigGroup:AddButton("Load Config", function()
        local targetName = lib.Flags["ConfigList"]
        if targetName and targetName ~= "" then
            self:Load(targetName)
        end
    end)

    ConfigGroup:AddButton("Delete Config", function()
        local targetName = lib.Flags["ConfigList"]
        if targetName and self:Delete(targetName) then
            local updated = self:GetConfigList()
            ListDrop:SetValues(updated)
            ListDrop:SetValue(updated[1] or "default")
        end
    end)

    ConfigGroup:AddButton("Refresh List", function()
        ListDrop:SetValues(self:GetConfigList())
    end)
end

return SaveManager
