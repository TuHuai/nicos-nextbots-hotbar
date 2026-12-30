if not game:IsLoaded() then
	game.Loaded:Wait()
end

local Players = game:GetService("Players")
local LocalizationService = game:GetService("LocalizationService")

local player = Players.LocalPlayer
if not player then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
	player = Players.LocalPlayer
end

local function tryGetLocale(getter)
	local ok, result = pcall(getter)
	if ok and type(result) == "string" and result ~= "" then
		return result:lower()
	end
	return nil
end

local locale = tryGetLocale(function()
	return LocalizationService:GetTranslatorForPlayerAsync(player).LocaleId
end)

if not locale then
	locale = tryGetLocale(function()
		return player.LocaleId
	end)
end

local isChinese = locale == nil or locale:match("^zh") ~= nil

if isChinese then
	loadstring(game:HttpGet("https://raw.githubusercontent.com/TuHuai/nicos-nextbots-hotbar/refs/heads/main/nn_hotbar.luau"))()
else
	loadstring(game:HttpGet("https://raw.githubusercontent.com/TuHuai/nicos-nextbots-hotbar/refs/heads/main/nn_hotbar.en.luau"))()
end