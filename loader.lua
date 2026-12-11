--[[  Attention HUB loader (no-key)
      Host this file on GitHub (raw). Users run:
         loadstring(game:HttpGet("https://raw.githubusercontent.com/<you>/attention-hub/main/loader.lua"))()
      Flow: detect game by GameId -> fetch its script from the worker -> run it.
      No script lives here; the worker holds the per-game scripts.
]]

local ENDPOINT = "https://attention-hub.murhusey0.workers.dev"

local HttpService = game:GetService("HttpService")

local function getHwid()
	local ok, id = pcall(function()
		if type(gethwid) == "function" then return gethwid() end
		return game:GetService("RbxAnalyticsService"):GetClientId()
	end)
	return (ok and type(id) == "string" and id) or "unknown"
end

local function notify(title, text)
	pcall(function()
		game:GetService("StarterGui"):SetCore("SendNotification", { Title = title, Text = text, Duration = 6 })
	end)
	warn("[Attention HUB] " .. text)
end

local function httpPost(path, data)
	local body = HttpService:JSONEncode(data)
	local req = (syn and syn.request) or (http and http.request) or http_request or request or (fluxus and fluxus.request)
	if req then
		local res = req({ Url = ENDPOINT .. path, Method = "POST",
			Headers = { ["Content-Type"] = "application/json" }, Body = body })
		return res and res.Body
	end
	return game:HttpGet(ENDPOINT .. path .. "?gameid=" .. tostring(data.gameid or "") .. "&hwid=" .. HttpService:UrlEncode(data.hwid or ""))
end

task.spawn(function()
	local ok, res = pcall(function()
		return HttpService:JSONDecode(httpPost("/script", { gameid = tostring(game.GameId), hwid = getHwid() }))
	end)
	if not ok or type(res) ~= "table" then
		notify("Attention HUB", "Could not reach the server.")
		return
	end
	if not res.ok then
		notify("Attention HUB", tostring(res.err))
		return
	end
	local fn = loadstring(res.script)
	if fn then
		fn()
	else
		notify("Attention HUB", "Failed to load script.")
	end
end)
