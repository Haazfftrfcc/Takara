-- ThemeManager.lua
local ThemeManager = {
    Library = nil,
    Presets = {
        ["Obsidian Default"] = {
            Background = Color3.fromRGB(16, 16, 18),
            MainColor = Color3.fromRGB(24, 24, 27),
            AccentColor = Color3.fromRGB(124, 92, 255),
            OutlineColor = Color3.fromRGB(48, 48, 54),
            FontColor = Color3.fromRGB(240, 240, 245),
        },
        ["Linoria Red"] = {
            Background = Color3.fromRGB(18, 18, 18),
            MainColor = Color3.fromRGB(26, 26, 26),
            AccentColor = Color3.fromRGB(220, 50, 50),
            OutlineColor = Color3.fromRGB(50, 50, 50),
            FontColor = Color3.fromRGB(245, 245, 245),
        },
        ["Cyber Cyan"] = {
            Background = Color3.fromRGB(13, 18, 24),
            MainColor = Color3.fromRGB(20, 28, 36),
            AccentColor = Color3.fromRGB(0, 210, 255),
            OutlineColor = Color3.fromRGB(40, 55, 70),
            FontColor = Color3.fromRGB(235, 245, 255),
        },
        ["Emerald Dark"] = {
            Background = Color3.fromRGB(14, 20, 17),
            MainColor = Color3.fromRGB(21, 30, 25),
            AccentColor = Color3.fromRGB(46, 204, 113),
            OutlineColor = Color3.fromRGB(42, 60, 50),
            FontColor = Color3.fromRGB(238, 248, 242),
        }
    }
}

function ThemeManager:SetLibrary(lib)
    self.Library = lib
end

function ThemeManager:ApplyPreset(presetName)
    local lib = self.Library
    local preset = self.Presets[presetName]
    if not lib or not preset then return end

    for key, color in pairs(preset) do
        lib.Theme[key] = color
        if lib.Options["Theme_" .. key] then
            lib.Options["Theme_" .. key]:SetValue(color)
        end
    end
    lib:UpdateColors()
end

function ThemeManager:ApplyToTab(TargetTab)
    local lib = self.Library
    TargetTab = TargetTab or (lib and lib.SettingTab)
    if not lib or not TargetTab then return end

    local ThemeGroup = TargetTab:AddGroupbox("UI Theme")

    -- 프리셋 선택 드롭다운
    local presetNames = {}
    for name in pairs(self.Presets) do
        table.insert(presetNames, name)
    end
    table.sort(presetNames)

    ThemeGroup:AddDropdown("ThemePreset", {
        Text = "Preset",
        Values = presetNames,
        Default = "Obsidian Default",
        Callback = function(val)
            self:ApplyPreset(val)
        end
    })

    -- 개별 색상 조정 (AccentColor 변경 시 토글 버튼까지 자동 동기화)
    local colorKeys = {
        { Key = "AccentColor", Label = "Accent (Toggle)" },
        { Key = "Background", Label = "Background" },
        { Key = "MainColor", Label = "Main / Box" },
        { Key = "OutlineColor", Label = "Gray Border" },
        { Key = "FontColor", Label = "Font Color" },
    }

    for _, item in ipairs(colorKeys) do
        ThemeGroup:AddColorPicker("Theme_" .. item.Key, {
            Text = item.Label,
            Default = lib.Theme[item.Key],
            Callback = function(newColor)
                lib.Theme[item.Key] = newColor
                lib:UpdateColors()
            end
        })
    end
end

return ThemeManager
