--[[  Attention HUB loader
      Host this file on GitHub (raw). Users run:
         loadstring(game:HttpGet("https://raw.githubusercontent.com/<you>/attention-hub/main/loader.lua"))()
      Flow:
         1. Key UI  ->  2. verify key (must pass)  ->  3. detect game by GameId  ->  4. run its script
      No script lives here; the worker returns it only for a valid key + supported game.
]]

local ENDPOINT = "https://attention-hub.murhusey0.workers.dev"
local GETKEY_LINK = "https://loot-link.com/s?z5ctN7Vh"  -- LootLabs ad-gated 12h key

-- Branding (your uploaded image asset ids)
local LOGO = "rbxassetid://140493008583594"
local BANNER = "rbxassetid://117035599988151"
local ACCENT = Color3.fromRGB(255, 28, 60)

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local player = Players.LocalPlayer

local function getHwid()
	local ok, id = pcall(function()
		if type(gethwid) == "function" then return gethwid() end
		return game:GetService("RbxAnalyticsService"):GetClientId()
	end)
	return (ok and type(id) == "string" and id) or "unknown"
end

local function httpPost(path, data)
	local body = HttpService:JSONEncode(data)
	local req = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
	if req then
		local res = req({ Url = ENDPOINT .. path, Method = "POST",
			Headers = { ["Content-Type"] = "application/json" }, Body = body })
		return res and res.Body
	end
	-- GET fallback (key goes in the query)
	return game:HttpGet(ENDPOINT .. path .. "?key=" .. HttpService:UrlEncode(data.key or "")
		.. "&gameid=" .. tostring(data.gameid or "") .. "&hwid=" .. HttpService:UrlEncode(data.hwid or ""))
end

local function call(path, data)
	local ok, res = pcall(function()
		return HttpService:JSONDecode(httpPost(path, data))
	end)
	if not ok or type(res) ~= "table" then
		return { ok = false, err = "Could not reach the server." }
	end
	return res
end

-- Runs the whole flow for a given key. onStage(text) updates a status label.
local function run(key, onStage, onDone)
	task.spawn(function()
		local hwid = getHwid()
		onStage("Verifying key...")
		local v = call("/verify", { key = key, hwid = hwid })
		if not v.ok then onDone(false, v.err); return end

		onStage("Key OK. Detecting game...")
		local gameid = tostring(game.GameId)
		local s = call("/script", { key = key, hwid = hwid, gameid = gameid })
		if not s.ok then onDone(false, s.err); return end

		onStage("Loading...")
		local fn = loadstring(s.script)
		if fn then onDone(true, nil); fn()
		else onDone(false, "Failed to load script.") end
	end)
end

-- If a key is supplied directly, skip the UI
local preset = (getgenv and getgenv().AttentionKey) or _G.AttentionKey
if preset and preset ~= "" then
	run(preset, function(_) end, function(ok, err)
		if not ok then warn("[Attention HUB] " .. tostring(err)) end
	end)
	return
end

-- ===================== Key UI =====================
local gui = Instance.new("ScreenGui")
gui.Name = "AttentionKeyUI"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = 999
local okHui, hui = pcall(function() return gethui and gethui() end)
gui.Parent = (okHui and hui) or player:WaitForChild("PlayerGui")

local shade = Instance.new("Frame")
shade.Size = UDim2.fromScale(1, 1); shade.BackgroundColor3 = Color3.new(0, 0, 0)
shade.BackgroundTransparency = 0.4; shade.BorderSizePixel = 0; shade.Parent = gui

local box = Instance.new("Frame")
box.AnchorPoint = Vector2.new(0.5, 0.5); box.Position = UDim2.fromScale(0.5, 0.5)
box.Size = UDim2.fromOffset(340, 320); box.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
box.BorderSizePixel = 0; box.Parent = gui
local bc = Instance.new("UICorner"); bc.CornerRadius = UDim.new(0, 14); bc.Parent = box
local bs = Instance.new("UIStroke"); bs.Color = ACCENT; bs.Thickness = 1.5; bs.Transparency = 0.3; bs.Parent = box

local banner = Instance.new("ImageLabel")
banner.Size = UDim2.new(1, 0, 0, 96); banner.BackgroundTransparency = 1
banner.Image = BANNER; banner.ScaleType = Enum.ScaleType.Crop; banner.Parent = box
local bnc = Instance.new("UICorner"); bnc.CornerRadius = UDim.new(0, 14); bnc.Parent = banner

local title = Instance.new("TextLabel")
title.BackgroundTransparency = 1; title.Position = UDim2.new(0, 0, 0, 104); title.Size = UDim2.new(1, 0, 0, 24)
title.Font = Enum.Font.GothamBold; title.TextSize = 18; title.TextColor3 = Color3.new(1, 1, 1)
title.Text = "Attention HUB"; title.Parent = box

local input = Instance.new("TextBox")
input.AnchorPoint = Vector2.new(0.5, 0); input.Position = UDim2.new(0.5, 0, 0, 140); input.Size = UDim2.new(1, -40, 0, 38)
input.BackgroundColor3 = Color3.fromRGB(38, 38, 44); input.BorderSizePixel = 0
input.Font = Enum.Font.Code; input.TextSize = 15; input.TextColor3 = Color3.new(1, 1, 1)
input.PlaceholderText = "Paste your key"; input.ClearTextOnFocus = false; input.Text = ""; input.Parent = box
local ic = Instance.new("UICorner"); ic.CornerRadius = UDim.new(0, 8); ic.Parent = input

local status = Instance.new("TextLabel")
status.BackgroundTransparency = 1; status.Position = UDim2.new(0, 0, 0, 184); status.Size = UDim2.new(1, 0, 0, 20)
status.Font = Enum.Font.Gotham; status.TextSize = 13; status.TextColor3 = Color3.fromRGB(180, 180, 190)
status.Text = ""; status.Parent = box

local function mkBtn(text, y, color)
	local b = Instance.new("TextButton")
	b.AnchorPoint = Vector2.new(0.5, 0); b.Position = UDim2.new(0.5, 0, 0, y); b.Size = UDim2.new(1, -40, 0, 40)
	b.BackgroundColor3 = color; b.BorderSizePixel = 0; b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold; b.TextSize = 15; b.TextColor3 = Color3.new(1, 1, 1); b.Text = text; b.Parent = box
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = b
	return b
end

local getBtn = mkBtn("Get Key (12h free)", 212, Color3.fromRGB(42, 42, 50))
local loadBtn = mkBtn("Load", 260, ACCENT)

getBtn.Activated:Connect(function()
	if setclipboard then pcall(setclipboard, GETKEY_LINK) end
	status.Text = "Key link copied - open it in your browser."
end)

local busy = false
loadBtn.Activated:Connect(function()
	if busy then return end
	local key = input.Text:gsub("%s+", "")
	if key == "" then status.Text = "Enter a key first."; return end
	busy = true
	run(key,
		function(stage) status.Text = stage end,
		function(ok, err)
			busy = false
			if ok then gui:Destroy()
			else status.Text = err end
		end)
end)

-- drag by the title/banner area
local dragging, ds, sp
local function beginDrag(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		dragging = true; ds = i.Position; sp = box.Position
	end
end
title.InputBegan:Connect(beginDrag)
banner.InputBegan:Connect(beginDrag)
UserInputService.InputChanged:Connect(function(i)
	if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
		local d = i.Position - ds
		box.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
	end
end)
UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)
