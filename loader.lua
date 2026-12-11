--[[  Attention HUB loader (key system via Linkvertise)
      Host on GitHub (raw). Users run:
         loadstring(game:HttpGet("https://raw.githubusercontent.com/<you>/attention-hub/main/loader.lua"))()
      Flow: key UI -> verify key -> detect game by GameId -> run its script.
      No script lives here; the worker holds the per-game scripts.
]]

local ENDPOINT = "https://attention-hub.murhusey0.workers.dev"
-- Both lead to the same /getkey page; work.ink is usually faster than Linkvertise.
local LINK_WORKINK = "https://work.ink/3eoS/attention-hub"
-- Bypass-protected links (third-party key gate in front of Linkvertise / LootLabs)
local LINK_LINKVERTISE = "https://kys.linkvertise.lol/DTOM/19894c5d-0bed-47c1-a038-e5c02a3e7e5a#Dashboard"
local LINK_LOOTLABS = "https://kys.linkvertise.lol/DTOM/e38050b5-970c-49b9-9fd1-848a1b893165#Dashboard"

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

local function run(key, onStage, onDone)
	task.spawn(function()
		local hwid = getHwid()
		onStage("Verifying key...")
		local v = call("/verify", { key = key, hwid = hwid })
		if not v.ok then onDone(false, v.err); return end

		onStage("Key OK. Detecting game...")
		local s = call("/script", { key = key, hwid = hwid, gameid = tostring(game.GameId) })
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
box.Size = UDim2.fromOffset(340, 352); box.BackgroundColor3 = Color3.fromRGB(22, 22, 26)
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

-- w: X scale width, xoff: X offset (for side-by-side buttons)
local function mkBtn(text, y, color, w, xoff, textSize)
	local b = Instance.new("TextButton")
	b.Position = UDim2.new(0, xoff, 0, y); b.Size = UDim2.new(w, 0, 0, 36)
	b.BackgroundColor3 = color; b.BorderSizePixel = 0; b.AutoButtonColor = true
	b.Font = Enum.Font.GothamBold; b.TextSize = textSize or 15; b.TextColor3 = Color3.new(1, 1, 1); b.Text = text; b.Parent = box
	local cc = Instance.new("UICorner"); cc.CornerRadius = UDim.new(0, 8); cc.Parent = b
	return b
end

-- "Get Key" buttons: work.ink full width (recommended), then Linkvertise + LootLabs
local keyLbl = Instance.new("TextLabel")
keyLbl.BackgroundTransparency = 1; keyLbl.Position = UDim2.new(0, 20, 0, 204); keyLbl.Size = UDim2.new(1, -40, 0, 14)
keyLbl.Font = Enum.Font.Gotham; keyLbl.TextSize = 11; keyLbl.TextColor3 = Color3.fromRGB(150, 150, 160)
keyLbl.TextXAlignment = Enum.TextXAlignment.Left; keyLbl.Text = "Get a free 12h key:"; keyLbl.Parent = box

local workBtn = mkBtn("work.ink  (fastest)", 220, Color3.fromRGB(60, 120, 90), 1, 20, 14)
workBtn.Size = UDim2.new(1, -40, 0, 32)

local lvBtn = mkBtn("Linkvertise", 258, Color3.fromRGB(42, 42, 50), 0.5, 20, 12)
lvBtn.Size = UDim2.new(0.5, -22, 0, 32)
local lootBtn = mkBtn("LootLabs", 258, Color3.fromRGB(42, 42, 50), 0.5, 0, 12)
lootBtn.Position = UDim2.new(0.5, 2, 0, 258); lootBtn.Size = UDim2.new(0.5, -22, 0, 32)

local loadBtn = mkBtn("Load", 298, ACCENT, 1, 20, 15)
loadBtn.Size = UDim2.new(1, -40, 0, 40)

local function copyLink(link)
	if setclipboard then pcall(setclipboard, link) end
	status.Text = "Key link copied - open it in your browser."
end
workBtn.Activated:Connect(function() copyLink(LINK_WORKINK) end)
lvBtn.Activated:Connect(function() copyLink(LINK_LINKVERTISE) end)
lootBtn.Activated:Connect(function() copyLink(LINK_LOOTLABS) end)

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
