-- ============================================================
-- ATOMIC HUB + EVADE ALL-IN-ONE v18.0
-- + Tracer ESP, Box ESP, Distance ESP, Jump Power
-- + Nextbot ESP (Nextbot! ⚠️ + "Name" [123m])
-- + Notify Warning Nextbot approaching (radius 40)
-- + SafeZones ESP
-- + Tab Main / Visual / Low Quality / Movement / Misc / Config / Settings
-- + Theme default: WindUIPurple + Title gradient ungu
-- + Fullbright/NightSky/NoFog locked via Heartbeat
-- + NO Noclip, NO Infinite Jump
-- + Hold Jump Button (Landed + landedDelay 0.005s)
-- + Movement Speed slider (1-50), CFrame Speed Boost, First Person Cam Fix
-- + WindUI loader: Hybrid (retry + cache)
-- + Background: rbxassetid://138265890269057
-- + Open button: rbxassetid://113214063405304
-- + Spawn Part Decal: rbxassetid://78716225550425 (fallback 100895747289951)
-- + Anti Nextbot: SafeZones -> BasePart "SafeZone" -> farthest Map BasePart / Spawn Part
-- + Timer HUD v11 (ServerStateRegistryService + Remote Time, NO fallback)
-- ============================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Lighting = game:GetService("Lighting")
local VirtualInputManager = game:GetService("VirtualInputManager")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")

-- ================= WINDUI V2 LOADER (Hybrid) =================
local WindUI = nil
do
	local ok, lib = pcall(function()
		return loadstring(game:HttpGet("https://raw.githubusercontent.com/edwin3166/wind-ui-mod/main/WindUI-Hybrid.lua"))()
	end)
	if ok and type(lib) == "table" and (lib.CreateWindow or lib.Window) then
		WindUI = lib
		print("[Atomic Hub] WindUI loaded via Hybrid.")
	end
	if not WindUI then
		local urls = {
			"https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
			"https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
			"https://raw.githubusercontent.com/Footagesus/WindUI/refs/heads/main/main_example.lua",
		}
		for _, url in ipairs(urls) do
			local okSrc, src = pcall(function() return game:HttpGet(url) end)
			if okSrc and type(src) == "string" and #src > 1000 and not src:find("404: Not Found") then
				local fn = loadstring(src)
				if fn then
					local okRun, lib2 = pcall(fn)
					if okRun and type(lib2) == "table" and (lib2.CreateWindow or lib2.Window) then
						WindUI = lib2
						print("[Atomic Hub] WindUI loaded from fallback: " .. url)
						break
					end
				end
			end
		end
	end
	if not WindUI then
		warn("[Atomic Hub + Evade] Failed to load WindUI.")
		return
	end
end

-- ================= THEME: WindUIPurple =================
pcall(function()
	WindUI:AddTheme({
		Name = "WindUIPurple",
		Accent = Color3.fromHex("#8b5cf6"),
		Background = Color3.fromHex("#120e1f"),
		BackgroundTransparency = 0.08,
		Button = Color3.fromHex("#241a3d"),
		Text = Color3.fromHex("#f5f3ff"),
		Placeholder = Color3.fromHex("#8b80a8"),
		Outline = Color3.fromHex("#3d2f66"),
		Icon = Color3.fromHex("#c4b5fd"),
		Toggle = Color3.fromHex("#8b5cf6"),
		Slider = Color3.fromHex("#8b5cf6"),
		Checkbox = Color3.fromHex("#8b5cf6"),
		Dialog = Color3.fromHex("#1a1230"),
		DialogBackgroundTransparency = 0.1,
		ElementBackground = Color3.fromHex("#1f1638"),
		ElementBackgroundTransparency = 0.35,
	})
	WindUI:SetTheme("WindUIPurple")
end)

local lp = Players.LocalPlayer
if not lp then
	repeat task.wait(0.1) until Players.LocalPlayer
	lp = Players.LocalPlayer
end
local WS = Workspace

-- ================= BACKGROUND =================
local BG_MAIN_IMAGE = "rbxassetid://138265890269057"
local BG_OPEN_IMAGE = "rbxassetid://113214063405304"

-- ================= CONFIG =================
local DEFAULT_CONFIG = {
	-- Farm
	farmEnabled = false,
	farmInterval = 0.3,
	tpOffset = Vector3.new(0, 1, 0),
	pickupWait = 0.7,

	-- Spawn Part
	spawnPartEnabled = false,
	spawnWait = 0.5,
	spawnPartName = "AutoFarmSpawn",
	spawnPartSize = Vector3.new(65, 2, 65),
	spawnPartColor = Color3.fromRGB(0, 0, 0),
	spawnPartTransparency = 0,
	spawnHeightOffset = Vector3.new(0, 5, 0),
	spawnYOffset = 1000,
	fallThreshold = 150,
	spawnSafeRadius = 300,
	animeImageId = "rbxassetid://78716225550425",
	animeImageFallback = "rbxassetid://100895747289951",
	animeFaces = { Enum.NormalId.Top, Enum.NormalId.Bottom },

	-- Anti Nextbot
	antiBotEnabled = false,
	nextbotDetectRadius = 30,
	nextbotWaitAfterEscape = 0.5,
	nextbotWarnRadius = 40,
	nextbotEspEnabled = true,
	nextbotEspColor = Color3.fromRGB(255, 60, 60),
	nextbotEspDistColor = Color3.fromRGB(255, 255, 255),
	nextbotWarnNotifyEnabled = true,

	-- SafeZones ESP
	safeZoneEspEnabled = false,
	safeZoneEspColor = Color3.fromRGB(0, 255, 120),

	-- Revive
	selfReviveEnabled = false,
	autoReviveEnabled = false,
	reviveCheckInterval = 0.25,
	reviveCooldown = 1.0,
	clickCooldown = 2.3,
	reviveTimeValue = 2.2,

	-- Anti AFK
	antiAfkEnabled = false,
	antiAfkInterval = 60,
	antiAfkTapPos = Vector2.new(0.5, 0.02),
	antiAfkJumpEnabled = true,

	-- Player ESP
	playerEspEnabled = true,
	espAliveColor = Color3.fromRGB(0, 255, 0),
	espDownedColor = Color3.fromRGB(255, 255, 0),
	tracerEspEnabled = false,
	tracerColor = Color3.fromRGB(255, 255, 255),
	tracerThickness = 1,
	boxEspEnabled = false,
	boxColor = Color3.fromRGB(0, 255, 0),
	boxTransparency = 0.5,
	boxThickness = 1,
	distanceEspEnabled = false,

	-- Lighting
	fullbrightEnabled = true,
	nightSkyEnabled = true,
	noFogEnabled = true,
	noParticlesEnabled = false,

	-- Performance
	fpsBoosterEnabled = false,
	noTextureEnabled = false,

	-- Movement
	infSlideEnabled = true,
	infSlideBoost = 6.5,
	holdJumpEnabled = true,
	holdJumpButtonEnabled = true,
	minJumpInterval = 0.08,
	landedDelay = 0.005,
	jumpArea = { xMin = 0.88, xMax = 0.98, yMin = 0.63, yMax = 0.80 },
	jumpPowerEnabled = false,
	jumpPowerValue = 50,
	valueSpeed = 16,
	cFrameSpeedBoostEnabled = false,
	firstPersonCamFixEnabled = true,

	-- Timer HUD
	timerHudState = false,

	-- Interface
	theme = "WindUIPurple",
	windowTransparency = 0.08,
	uiScale = 1.0,
	backgroundImageEnabled = true,
	backgroundImageUrl = "",
	confirmRejoin = true,
	confirmDestroy = true,
	autoRejoinOnKick = false,
	autoLoadOnExecute = false,

	debugErrors = false,
}

local CONFIG = {}
for k, v in pairs(DEFAULT_CONFIG) do CONFIG[k] = v end

-- ================= STATE =================
local running = true
local lastFarm, lastEscape, escapeUntil, totalTicketsFound = 0, 0, 0, 0
local isEscaping, lastRevive, lastPickupTime, lastAntiAfk = false, 0, 0, 0
local spawnPart, spawnCFrame, spawnY = nil, nil, nil
local lastMapSig, lastMapCheck = nil, 0
local lastClick, cachedHealBtn = 0, nil
local playerEspChars = {}
local originalParticles = setmetatable({}, { __mode = "k" })

local ReportJumps = nil
local activeTouches = {}
local isHoldingJumpButton = false
local lastJumpTime = 0
local jumpCounter = 1
local justLanded = false
local landedAt = 0
local bhopLandedFlag = false
local hum = nil

local Connections = {}
local State = {
	IsHoldingJump = false,
	ValueSpeed = 16,
	ActiveCFrameSpeedBoost = false,
}

local nextbotWarnCooldown = {}
local NEXTBOT_WARN_COOLDOWN = 3

local originalMaterials = setmetatable({}, { __mode = "k" })
local originalQualityLevel = nil

local KEYBINDS = {
	antiBot = "F1",
	autoFarm = "F2",
	spawnPart = "F3",
	timerHud = "F4",
	holdJumpBtn = "F5",
	espPlayer = "F6",
}
local keybindConns = {}

local followTarget = nil
local followConn = nil

local UI_MAP = {}
local Window = nil

local CONFIG_FOLDER = "AtomicHub"
local CONFIG_FILE = "AtomicHub/config.json"

-- ================= CONFIG IO =================
local function ensureFolder()
	if makefolder and isfolder then
		if not isfolder(CONFIG_FOLDER) then pcall(function() makefolder(CONFIG_FOLDER) end) end
	end
end

local function writeConfigFile()
	local ok = pcall(function()
		if not (writefile and HttpService) then return false end
		ensureFolder()
		local data = {}
		for k, v in pairs(CONFIG) do
			if type(v) == "Vector3" then
				data[k] = { __vector = true, x = v.X, y = v.Y, z = v.Z }
			elseif type(v) == "Color3" then
				data[k] = { __color3 = true, r = v.R, g = v.G, b = v.B }
			elseif type(v) == "EnumItem" then
				data[k] = tostring(v)
			elseif type(v) == "table" then
			else
				data[k] = v
			end
		end
		writefile(CONFIG_FILE, HttpService:JSONEncode(data))
		return true
	end)
	return ok
end

local function readConfigFile()
	local ok, data = pcall(function()
		if not (readfile and isfile and isfile(CONFIG_FILE)) then return nil end
		local raw = readfile(CONFIG_FILE)
		if not raw or raw == "" then return nil end
		local dec = HttpService:JSONDecode(raw)
		local out = {}
		for k, v in pairs(dec) do
			if type(v) == "table" then
				if v.__vector then
					out[k] = Vector3.new(v.x or 0, v.y or 0, v.z or 0)
				elseif v.__color3 then
					out[k] = Color3.new(v.r or 0, v.g or 0, v.b or 0)
				end
			else
				out[k] = v
			end
		end
		return out
	end)
	if ok then return data end
	return nil
end

-- ================= UTILS =================
local function safeCall(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok and CONFIG.debugErrors then print("[Error]", err) end
	return ok
end

local function safeLoop(fn, interval)
	task.spawn(function()
		while running do
			pcall(fn)
			task.wait(interval or 1)
		end
	end)
end

local function notify(title, content, dur)
	if WindUI and WindUI.Notify then
		pcall(function()
			WindUI:Notify({ Title = title, Content = content, Duration = dur or 3 })
		end)
	end
end

local function confirmDialog(title, content, buttons)
	if Window and Window.Dialog then
		Window:Dialog({
			Title = title or "Confirm",
			Content = content or "Are you sure?",
			Buttons = buttons or {
				{ Title = "Yes", Variant = "Primary", Callback = function() end },
				{ Title = "Cancel", Variant = "Tertiary", Callback = function() end },
			},
		})
	end
end

pcall(function()
	local shared = ReplicatedStorage:FindFirstChild("Shared", true)
	if shared and shared:FindFirstChild("UserData", true)
		and shared.UserData:FindFirstChild("Remotes", true) then
		ReportJumps = shared.UserData.Remotes:FindFirstChild("ReportJumps", true)
	end
end)

-- ================= WINDOW =================
Window = WindUI:CreateWindow({
	Title = "Atomic Hub",
	Icon = "crown",
	Author = "Atomic Hub",
	Folder = "AtomicHub",
	Size = UDim2.fromOffset(840, 540),
	Theme = "WindUIPurple",
	TwoColumns = true,

	Background = BG_MAIN_IMAGE,
	BackgroundImageTransparency = 0.25,
	Transparent = true,

	User = {
		Enabled = true,
		Subtitle = "Atomic Hub",
		Profile = { Enabled = true, Custom = true, Title = "Local Player" },
	},
})

pcall(function()
	if BG_OPEN_IMAGE ~= "" and Window.EditOpenButton then
		Window:EditOpenButton({
			Title = "EVADE",
			Icon = "zap",
			IconColor = Color3.fromRGB(255, 255, 255),
			CornerRadius = UDim.new(1, 0),
			StrokeThickness = 2,
			StrokeColor = Color3.fromRGB(140, 190, 255),
			Color = ColorSequence.new(Color3.fromRGB(10, 10, 15)),
			Enabled = true,
			Draggable = true,
			OnlyMobile = false,
			Size = UDim2.new(0, 56, 0, 56),
			Image = BG_OPEN_IMAGE,
			ImageTransparency = 0.1,
		})
	end
end)

-- ================= TITLE COLORING =================
task.spawn(function()
	task.wait(0.5)
	local pg = lp:FindFirstChild("PlayerGui")
	local folderGui = pg and pg:FindFirstChild("AtomicHub")
	if not folderGui then return end
	for _, d in ipairs(folderGui:GetDescendants()) do
		if d:IsA("TextLabel") and tostring(d.Text):find("Atomic Hub", 1, true) then
			pcall(function()
				d.TextColor3 = Color3.fromHex("#c084fc")
				d.TextStrokeColor3 = Color3.fromHex("#1a0f2e")
				d.TextStrokeTransparency = 0.2
				d.Font = Enum.Font.GothamBlack

				local stroke = Instance.new("UIStroke")
				stroke.Color = Color3.fromHex("#8b5cf6")
				stroke.Thickness = 1.5
				stroke.Transparency = 0.3
				stroke.Parent = d

				local grad = Instance.new("UIGradient")
				grad.Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0.0, Color3.fromHex("#ffffff")),
					ColorSequenceKeypoint.new(0.35, Color3.fromHex("#d8b4fe")),
					ColorSequenceKeypoint.new(0.7, Color3.fromHex("#8b5cf6")),
					ColorSequenceKeypoint.new(1.0, Color3.fromHex("#4c1d95")),
				})
				grad.Rotation = 90
				grad.Parent = d
			end)
		end
	end
end)

local MainTab = Window:Tab({ Title = "Main", Icon = "home" })
local VisualTab = Window:Tab({ Title = "Visual", Icon = "eye" })
local LowQualityTab = Window:Tab({ Title = "Low Quality", Icon = "gauge" })
local MovementTab = Window:Tab({ Title = "Movement", Icon = "activity" })
local MischTab = Window:Tab({ Title = "Misc", Icon = "box" })
local ConfigTab = Window:Tab({ Title = "Config", Icon = "save" })
local SettingsTab = Window:Tab({ Title = "Settings", Icon = "settings" })

local createSpawnPart, tpToSpawn, isAtSpawnArea
local applyNightSky, applyFullbright, applyNoFog
local updateAllPlayerEsp
local hideAllParticles, restoreAllParticles
local applyNoTexture, restoreTextures
local applyFpsBooster, restoreFpsBooster
local setTimerForce

-- ================= TAB: MAIN =================
do
	local FarmSec = MainTab:Section({ Title = "Auto Farm", Side = "Left", Collapsed = false })
	local t = FarmSec:Toggle({
		Title = "Auto Farm Tickets",
		Desc = "TP to ticket & pickup automatically",
		Value = CONFIG.farmEnabled,
		Callback = function(s) CONFIG.farmEnabled = s end
	})
	UI_MAP.farmEnabled = t
	t = FarmSec:Slider({
		Title = "Pickup Wait (seconds)",
		Desc = "Delay after TP to ticket",
		Value = { Min = 0.2, Max = 2.0, Default = 0.7 },
		Callback = function(v) CONFIG.pickupWait = v end
	})
	UI_MAP.pickupWait = t

	local AntiSec = MainTab:Section({ Title = "Anti Nextbot", Side = "Left", Collapsed = false })
	t = AntiSec:Toggle({
		Title = "Anti Nextbot",
		Desc = "Escape when nextbot enters radius 30",
		Value = CONFIG.antiBotEnabled,
		Callback = function(s) CONFIG.antiBotEnabled = s end
	})
	UI_MAP.antiBotEnabled = t
	t = AntiSec:Slider({
		Title = "Nextbot Detect Radius",
		Desc = "1 - 50",
		Value = { Min = 1, Max = 50, Default = 30 },
		Callback = function(v) CONFIG.nextbotDetectRadius = v end
	})
	UI_MAP.nextbotDetectRadius = t

	local ReviveSec = MainTab:Section({ Title = "Revive", Side = "Right", Collapsed = false })
	t = ReviveSec:Toggle({
		Title = "Self Revive",
		Desc = "Auto SetPlayerMode when dead",
		Value = CONFIG.selfReviveEnabled,
		Callback = function(s) CONFIG.selfReviveEnabled = s end
	})
	UI_MAP.selfReviveEnabled = t
	t = ReviveSec:Toggle({
		Title = "Auto Revive (HealIcon)",
		Desc = "Click HealIcon automatically when downed",
		Value = CONFIG.autoReviveEnabled,
		Callback = function(s) CONFIG.autoReviveEnabled = s end
	})
	UI_MAP.autoReviveEnabled = t

	local SpawnSec = MainTab:Section({ Title = "Spawn Part", Side = "Right", Collapsed = false })
	t = SpawnSec:Toggle({
		Title = "Spawn Part / TP Spawn",
		Desc = "ON = escape nextbot to Spawn | OFF = escape to SafeZones (farthest)",
		Value = CONFIG.spawnPartEnabled,
		Callback = function(state)
			CONFIG.spawnPartEnabled = state
			if state then
				pcall(function() createSpawnPart() end)
				task.wait(0.2)
				pcall(function() tpToSpawn() end)
				notify("Spawn Part ON", "Anti Nextbot will escape to Spawn Part.")
			else
				notify("Spawn Part OFF", "Anti Nextbot will escape to farthest SafeZone.")
			end
		end,
	})
	UI_MAP.spawnPartEnabled = t

	local AntiAfkSec = MainTab:Section({ Title = "Anti AFK", Side = "Left", Collapsed = false })
	t = AntiAfkSec:Toggle({
		Title = "Anti AFK",
		Desc = "Ghost tap + jump to prevent AFK kick",
		Value = CONFIG.antiAfkEnabled,
		Callback = function(s) CONFIG.antiAfkEnabled = s end
	})
	UI_MAP.antiAfkEnabled = t
end

-- ================= TAB: VISUAL =================
do
	local PlayerSec = VisualTab:Section({ Title = "Player ESP", Side = "Left", Collapsed = false })
	local t = PlayerSec:Toggle({ Title = "ESP Player & Downed", Desc = "Name & IS DOWNED status", Value = CONFIG.playerEspEnabled, Callback = function(s) CONFIG.playerEspEnabled = s; pcall(function() updateAllPlayerEsp() end) end })
	UI_MAP.playerEspEnabled = t
	PlayerSec:Colorpicker({ Title = "ESP Player Color (Alive)", Value = CONFIG.espAliveColor, Callback = function(c) CONFIG.espAliveColor = c end })
	PlayerSec:Colorpicker({ Title = "ESP Downed Color", Value = CONFIG.espDownedColor, Callback = function(c) CONFIG.espDownedColor = c end })

	local NextbotSec = VisualTab:Section({ Title = "Nextbot ESP", Side = "Left", Collapsed = false })
	t = NextbotSec:Toggle({
		Title = "Nextbot ESP ⚠️",
		Desc = "Show Nextbot! ⚠️ + \"Name\" [123m].",
		Value = CONFIG.nextbotEspEnabled,
		Callback = function(s) CONFIG.nextbotEspEnabled = s end,
	})
	UI_MAP.nextbotEspEnabled = t
	NextbotSec:Colorpicker({
		Title = "Nextbot ESP Name Color",
		Value = CONFIG.nextbotEspColor,
		Callback = function(c) CONFIG.nextbotEspColor = c end,
	})
	NextbotSec:Colorpicker({
		Title = "Nextbot ESP Distance Color",
		Value = CONFIG.nextbotEspDistColor,
		Callback = function(c) CONFIG.nextbotEspDistColor = c end,
	})
	t = NextbotSec:Toggle({
		Title = "Nextbot Warning Notify",
		Desc = "Notify warning when nextbot enters radius 40 & approaching you.",
		Value = CONFIG.nextbotWarnNotifyEnabled,
		Callback = function(s) CONFIG.nextbotWarnNotifyEnabled = s end,
	})
	UI_MAP.nextbotWarnNotifyEnabled = t

	local SafeSec = VisualTab:Section({ Title = "SafeZones ESP", Side = "Right", Collapsed = false })
	t = SafeSec:Toggle({
		Title = "SafeZones ESP",
		Desc = "Show SafeZone marker (label) on every SafeZone.",
		Value = CONFIG.safeZoneEspEnabled,
		Callback = function(s) CONFIG.safeZoneEspEnabled = s end,
	})
	UI_MAP.safeZoneEspEnabled = t
	SafeSec:Colorpicker({
		Title = "SafeZones ESP Color",
		Value = CONFIG.safeZoneEspColor,
		Callback = function(c) CONFIG.safeZoneEspColor = c end,
	})

	local TracerSec = VisualTab:Section({ Title = "Tracer / Box / Distance", Side = "Right", Collapsed = false })
	t = TracerSec:Toggle({ Title = "Tracer ESP", Desc = "Line from bottom of screen to player", Value = CONFIG.tracerEspEnabled, Callback = function(s) CONFIG.tracerEspEnabled = s end })
	UI_MAP.tracerEspEnabled = t
	TracerSec:Colorpicker({ Title = "Tracer Color", Value = CONFIG.tracerColor, Callback = function(c) CONFIG.tracerColor = c end })
	TracerSec:Slider({ Title = "Tracer Thickness", Desc = "Line thickness (1-5)", Value = { Min = 1, Max = 5, Default = 1 }, Callback = function(v) CONFIG.tracerThickness = v end })

	t = TracerSec:Toggle({ Title = "Box ESP", Desc = "2D box around player", Value = CONFIG.boxEspEnabled, Callback = function(s) CONFIG.boxEspEnabled = s end })
	UI_MAP.boxEspEnabled = t
	TracerSec:Colorpicker({ Title = "Box Color", Value = CONFIG.boxColor, Callback = function(c) CONFIG.boxColor = c end })
	TracerSec:Slider({ Title = "Box Fill Transparency", Desc = "Fill transparency (0-1)", Value = { Min = 0, Max = 1, Default = 0.5 }, Callback = function(v) CONFIG.boxTransparency = v end })
	TracerSec:Slider({ Title = "Box Thickness", Desc = "Line thickness (1-4)", Value = { Min = 1, Max = 4, Default = 1 }, Callback = function(v) CONFIG.boxThickness = v end })

	t = TracerSec:Toggle({ Title = "Distance ESP (Player)", Desc = "Show [123m] distance in player label", Value = CONFIG.distanceEspEnabled, Callback = function(s) CONFIG.distanceEspEnabled = s end })
	UI_MAP.distanceEspEnabled = t
end

-- ================= TAB: LOW QUALITY =================
do
	local LightSec = LowQualityTab:Section({ Title = "Lighting", Side = "Left", Collapsed = false })
	local t = LightSec:Toggle({ Title = "Fullbright", Desc = "Lock Lighting to fullbright (Heartbeat).", Value = CONFIG.fullbrightEnabled, Callback = function(s) CONFIG.fullbrightEnabled = s end })
	UI_MAP.fullbrightEnabled = t
	t = LightSec:Toggle({ Title = "Night Sky", Desc = "Lock Lighting to night sky (Heartbeat).", Value = CONFIG.nightSkyEnabled, Callback = function(s) CONFIG.nightSkyEnabled = s end })
	UI_MAP.nightSkyEnabled = t
	t = LightSec:Toggle({ Title = "No Fog", Desc = "Lock Fog to 100000 (Heartbeat).", Value = CONFIG.noFogEnabled, Callback = function(s) CONFIG.noFogEnabled = s end })
	UI_MAP.noFogEnabled = t

	local PerfSec = LowQualityTab:Section({ Title = "Performance", Side = "Right", Collapsed = false })
	t = PerfSec:Toggle({ Title = "No Particles", Value = CONFIG.noParticlesEnabled, Callback = function(s) CONFIG.noParticlesEnabled = s; if s then pcall(function() hideAllParticles() end) else pcall(function() restoreAllParticles() end) end end })
	UI_MAP.noParticlesEnabled = t
	t = PerfSec:Toggle({
		Title = "FPS Booster",
		Desc = "Lower rendering quality, disable shadows, cap FPS.",
		Value = CONFIG.fpsBoosterEnabled,
		Callback = function(s)
			CONFIG.fpsBoosterEnabled = s
			if s then pcall(function() applyFpsBooster() end) else pcall(function() restoreFpsBooster() end) end
		end,
	})
	UI_MAP.fpsBoosterEnabled = t
	t = PerfSec:Toggle({
		Title = "No Texture",
		Desc = "Replace all Map BasePart material to SmoothPlastic (reversible).",
		Value = CONFIG.noTextureEnabled,
		Callback = function(s)
			CONFIG.noTextureEnabled = s
			if s then pcall(function() applyNoTexture() end) else pcall(function() restoreTextures() end) end
		end,
	})
	UI_MAP.noTextureEnabled = t
end

-- ================= TAB: MOVEMENT =================
do
	local SlideSec = MovementTab:Section({ Title = "Infinite Slide", Side = "Left", Collapsed = false })
	local t = SlideSec:Toggle({ Title = "Infinite Slide", Desc = "Slide boost (negative Friction)", Value = CONFIG.infSlideEnabled, Callback = function(s) CONFIG.infSlideEnabled = s; getgenv().NeoInfSlide = s end })
	UI_MAP.infSlideEnabled = t
	SlideSec:Slider({ Title = "Inf Slide Boost", Desc = "1 - 15", Value = { Min = 1.0, Max = 15.0, Default = 6.5 }, Callback = function(v) CONFIG.infSlideBoost = v; getgenv().NeoInfSlideBoost = v end })

	local JumpSec = MovementTab:Section({ Title = "Jump", Side = "Left", Collapsed = false })
	t = JumpSec:Toggle({ Title = "Hold Jump (Auto Bhop — ReportJumps)", Desc = "Auto jump every landing", Value = CONFIG.holdJumpEnabled, Callback = function(s) CONFIG.holdJumpEnabled = s; if not s then bhopLandedFlag = false end end })
	UI_MAP.holdJumpEnabled = t
	t = JumpSec:Toggle({
		Title = "Hold Jump Button (Hold Jump Area)",
		Desc = "Hold game Jump button area (landedDelay 0.005s).",
		Value = CONFIG.holdJumpButtonEnabled,
		Callback = function(s)
			CONFIG.holdJumpButtonEnabled = s
			if not s then
				isHoldingJumpButton = false
				State.IsHoldingJump = false
			end
		end,
	})
	UI_MAP.holdJumpButtonEnabled = t
	t = JumpSec:Toggle({
		Title = "Jump Power Boost",
		Desc = "Override Humanoid.JumpPower",
		Value = CONFIG.jumpPowerEnabled,
		Callback = function(s)
			CONFIG.jumpPowerEnabled = s
			if s then
				local char = lp.Character
				local h = char and char:FindFirstChildOfClass("Humanoid")
				if h then
					pcall(function()
						h.UseJumpPower = true
						h.JumpPower = CONFIG.jumpPowerValue
					end)
				end
			else
				local char = lp.Character
				local h = char and char:FindFirstChildOfClass("Humanoid")
				if h then pcall(function() h.JumpPower = 50 end) end
			end
		end,
	})
	UI_MAP.jumpPowerEnabled = t
	JumpSec:Slider({
		Title = "Jump Power Value",
		Desc = "0 - 500 (default 50)",
		Value = { Min = 0, Max = 500, Default = 50 },
		Callback = function(v)
			CONFIG.jumpPowerValue = v
			if CONFIG.jumpPowerEnabled then
				local char = lp.Character
				local h = char and char:FindFirstChildOfClass("Humanoid")
				if h then
					pcall(function()
						h.UseJumpPower = true
						h.JumpPower = v
					end)
				end
			end
		end,
	})

	local SpeedSec = MovementTab:Section({ Title = "Speed & Camera", Side = "Right", Collapsed = false })
	t = SpeedSec:Slider({
		Title = "Movement Speed",
		Desc = "Humanoid.WalkSpeed 1 - 50 (default 16)",
		Value = { Min = 1, Max = 50, Default = 16 },
		Callback = function(v)
			CONFIG.valueSpeed = v
			State.ValueSpeed = v
			local char = lp.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			if h then pcall(function() h.WalkSpeed = v end) end
		end,
	})
	UI_MAP.valueSpeed = t
	t = SpeedSec:Toggle({
		Title = "CFrame Speed Boost",
		Desc = "Push HRP via CFrame every RenderStepped.",
		Value = CONFIG.cFrameSpeedBoostEnabled,
		Callback = function(v)
			CONFIG.cFrameSpeedBoostEnabled = v
			State.ActiveCFrameSpeedBoost = v
			if v then
				Connections["CFrameSpeed"] = RunService.RenderStepped:Connect(function()
					local char = lp.Character
					local hum2 = char and char:FindFirstChildOfClass("Humanoid")
					local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if char and hum2 and hrp and hum2.MoveDirection.Magnitude > 0 then
						hrp.CFrame = hrp.CFrame + hum2.MoveDirection * math.max(State.ValueSpeed, 1) * 0.08
					end
				end)
			elseif Connections["CFrameSpeed"] then
				pcall(function() Connections["CFrameSpeed"]:Disconnect() end)
				Connections["CFrameSpeed"] = nil
			end
		end,
	})
	UI_MAP.cFrameSpeedBoostEnabled = t
	t = SpeedSec:Toggle({
		Title = "First Person Camera Fix",
		Desc = "Hide character parts when camera enters first person.",
		Value = CONFIG.firstPersonCamFixEnabled,
		Callback = function(v)
			CONFIG.firstPersonCamFixEnabled = v
			if v then
				Connections["FirstPersonCamFix"] = RunService.RenderStepped:Connect(function()
					local char = lp.Character
					local cam = workspace.CurrentCamera
					if char and cam then
						local head = char:FindFirstChild("Head")
						if head then
							local isFirstPerson = (cam.CFrame.Position - head.Position).Magnitude < 2
							for _, part in pairs(char:GetChildren()) do
								if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then
									part.LocalTransparencyModifier = isFirstPerson and 1 or 0
								end
							end
						end
					end
				end)
			elseif Connections["FirstPersonCamFix"] then
				pcall(function() Connections["FirstPersonCamFix"]:Disconnect() end)
				Connections["FirstPersonCamFix"] = nil
			end
		end,
	})
	UI_MAP.firstPersonCamFixEnabled = t
end

-- ================= SELF REVIVE =================
local setModeRemote = nil
local function findRemote(name)
	local ok, r = pcall(function()
		for _, rootName in ipairs({"Remotes", "Events"}) do
			local root = ReplicatedStorage:FindFirstChild(rootName)
			if root then
				local found = root:FindFirstChild(name, true)
				if found then return found end
			end
		end
		return nil
	end)
	return ok and r or nil
end
safeCall(function() setModeRemote = findRemote("SetPlayerMode") end)
if not setModeRemote then
	task.spawn(function()
		for _ = 1, 40 do
			task.wait(0.5)
			safeCall(function() setModeRemote = findRemote("SetPlayerMode") end)
			if setModeRemote then break end
		end
	end)
end

local function IsDead()
	local ok, result = pcall(function()
		local char = lp.Character
		if not char or not char.Parent then return true end
		local h = char:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then return true end
		local ok2, downed = pcall(function() return char:GetAttribute("Downed") end)
		if ok2 and downed == true then return true end
		local ok3, downed2 = pcall(function() return lp:GetAttribute("Downed") end)
		if ok3 and downed2 == true then return true end
		return false
	end)
	return ok and result or false
end

safeLoop(function()
	if not CONFIG.selfReviveEnabled or not setModeRemote then return end
	local now = os.clock()
	if now - lastRevive < CONFIG.reviveCooldown then return end
	if IsDead() then
		lastRevive = now
		pcall(function() setModeRemote:FireServer(true) end)
	end
end, CONFIG.reviveCheckInterval)

-- ================= SPAWN PART =================
createSpawnPart = function()
	local existing = WS:FindFirstChild(CONFIG.spawnPartName)
	if existing and existing:IsA("BasePart") then
		local topGui = existing:FindFirstChild("AnimeSurface_" .. tostring(Enum.NormalId.Top))
		local topImg = topGui and topGui:FindFirstChild("AnimeImage")
		local valid = topImg ~= nil and topImg.Image ~= "" and topImg.Parent ~= nil

		if valid then
			pcall(function()
				existing.Size = CONFIG.spawnPartSize
				existing.Color = CONFIG.spawnPartColor
				existing.Transparency = CONFIG.spawnPartTransparency
			end)
			spawnPart, spawnCFrame, spawnY = existing, existing.CFrame, existing.Position.Y
			return existing
		else
			pcall(function() existing:Destroy() end)
			spawnPart, spawnCFrame, spawnY = nil, nil, nil
		end
	end

	local char = lp.Character
	if not char then return nil end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return nil end
	local pos = hrp.Position + Vector3.new(0, CONFIG.spawnYOffset, 0)

	local part = Instance.new("Part")
	part.Name = CONFIG.spawnPartName
	part.Size = CONFIG.spawnPartSize
	part.Position = pos
	part.Anchored = true
	part.CanCollide = true
	part.Transparency = CONFIG.spawnPartTransparency
	part.Color = CONFIG.spawnPartColor
	part.Material = Enum.Material.SmoothPlastic
	part.TopSurface = Enum.SurfaceType.Smooth
	part.BottomSurface = Enum.SurfaceType.Smooth
	part.Parent = WS

	for _, face in ipairs(CONFIG.animeFaces) do
		pcall(function()
			local surfaceGui = Instance.new("SurfaceGui")
			surfaceGui.Name = "AnimeSurface_" .. tostring(face)
			surfaceGui.Face = face
			surfaceGui.Adornee = part
			surfaceGui.AlwaysOnTop = false
			surfaceGui.LightInfluence = 0
			surfaceGui.PixelsPerStud = 50
			surfaceGui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			surfaceGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
			surfaceGui.Parent = part

			local image = Instance.new("ImageLabel")
			image.Name = "AnimeImage"
			image.Size = UDim2.new(1, 0, 1, 0)
			image.Position = UDim2.new(0, 0, 0, 0)
			image.BackgroundTransparency = 1
			image.BorderSizePixel = 0
			image.Image = CONFIG.animeImageId
			image.ImageColor3 = Color3.fromRGB(255, 255, 255)
			image.ScaleType = Enum.ScaleType.Stretch
			image.ZIndex = 1
			image.Parent = surfaceGui

			image.ImageFailed:Connect(function()
				if image.Image ~= CONFIG.animeImageFallback then
					image.Image = CONFIG.animeImageFallback
				end
			end)
		end)
	end

	pcall(function()
		local billboard = Instance.new("BillboardGui")
		billboard.Name = "SpawnLabel"
		billboard.AlwaysOnTop = true
		billboard.Size = UDim2.new(0, 200, 0, 50)
		billboard.StudsOffset = Vector3.new(0, 5, 0)
		billboard.Adornee = part
		billboard.Parent = part

		local label = Instance.new("TextLabel")
		label.Size = UDim2.new(1, 0, 0, 30)
		label.BackgroundTransparency = 1
		label.Text = "🏠 SPAWN (SKY)"
		label.TextColor3 = Color3.fromRGB(0, 255, 0)
		label.TextStrokeTransparency = 0.3
		label.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		label.Font = Enum.Font.GothamBold
		label.TextSize = 16
		label.Parent = billboard
	end)

	spawnPart, spawnCFrame, spawnY = part, part.CFrame, part.Position.Y
	return part
end

tpToSpawn = function()
	if not CONFIG.spawnPartEnabled then return false end
	if not spawnCFrame then
		pcall(createSpawnPart)
		if not spawnCFrame then return false end
	end
	local char = lp.Character
	if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	pcall(function() hrp.CFrame = spawnCFrame + CONFIG.spawnHeightOffset end)
	return true
end

isAtSpawnArea = function()
	if not spawnCFrame then return false end
	local char = lp.Character
	if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	local spawnPos = spawnCFrame.Position + CONFIG.spawnHeightOffset
	local delta = hrp.Position - spawnPos
	return Vector2.new(delta.X, delta.Z).Magnitude <= CONFIG.spawnSafeRadius and math.abs(delta.Y) <= 30
end

-- ================= ANTI NEXTBOT =================
local function getPlayerNames()
	local names = {}
	pcall(function()
		for _, p in ipairs(Players:GetPlayers()) do
			names[p.Name] = true
			if p.DisplayName and p.DisplayName ~= "" then names[p.DisplayName] = true end
		end
	end)
	return names
end

local function isNextbot(obj)
	if not obj or not obj:IsA("Model") then return false end
	local ok, result = pcall(function()
		local h = obj:FindFirstChildOfClass("Humanoid")
		if not h then return false end
		local playerNames = getPlayerNames()
		if playerNames[obj.Name] or obj.Name == "" then return false end
		return true
	end)
	return ok and result or false
end

local function findNearestNextbot(fromPos)
	local nearest, nearestDist = nil, math.huge
	pcall(function()
		local playersFolder = WS:FindFirstChild("Players")
		if not playersFolder then return end
		for _, obj in ipairs(playersFolder:GetChildren()) do
			if isNextbot(obj) then
				local r = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
				if r then
					local dist = (fromPos - r.Position).Magnitude
					if dist < nearestDist then nearest, nearestDist = obj, dist end
				end
			end
		end
	end)
	return nearest, nearestDist
end

local function findFarthestSafeZone(fromBotPos, fromMyPos)
	local map = WS:FindFirstChild("Map")
	if not map then return nil end

	local function scoreFor(pos)
		local distFromBot = (pos - fromBotPos).Magnitude
		local distFromMe = fromMyPos and (pos - fromMyPos).Magnitude or 0
		return distFromBot - math.max(0, distFromMe - 500) * 2
	end

	local function pickFarthest(folder)
		local bestPos, bestScore = nil, -math.huge
		pcall(function()
			for _, obj in ipairs(folder:GetDescendants()) do
				if obj:IsA("BasePart") and obj.CanCollide then
					local pos = obj.Position
					local sc = scoreFor(pos)
					if sc > bestScore then
						bestScore = sc
						bestPos = pos
					end
				end
			end
		end)
		return bestPos
	end

	local safeZonesFolder = map:FindFirstChild("SafeZones")
	if safeZonesFolder then
		local p = pickFarthest(safeZonesFolder)
		if p then return p end
	end

	local bestPos2, bestScore2 = nil, -math.huge
	pcall(function()
		for _, obj in ipairs(map:GetDescendants()) do
			if obj:IsA("BasePart") and obj.CanCollide then
				local nm = obj.Name
				if nm and nm:lower():find("safezone") then
					local pos = obj.Position
					local sc = scoreFor(pos)
					if sc > bestScore2 then
						bestScore2 = sc
						bestPos2 = pos
					end
				end
			end
		end
	end)
	if bestPos2 then return bestPos2 end

	local p3 = pickFarthest(map)
	if p3 then return p3 end

	return nil
end

local function escapeFromNextbot()
	local char = lp.Character
	if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	local myPos = hrp.Position
	local nextbot, dist = findNearestNextbot(myPos)
	if not nextbot or dist > CONFIG.nextbotDetectRadius then return false end

	if CONFIG.spawnPartEnabled then
		if not spawnCFrame then createSpawnPart() end
		if spawnCFrame then
			pcall(function() hrp.CFrame = spawnCFrame + CONFIG.spawnHeightOffset end)
			return true
		end
	end

	local botRoot = nextbot:FindFirstChild("HumanoidRootPart") or nextbot:FindFirstChild("Head")
	local botPos = botRoot and botRoot.Position or myPos

	local safePos = findFarthestSafeZone(botPos, myPos)
	if safePos then
		pcall(function() hrp.CFrame = CFrame.new(safePos + Vector3.new(0, 3, 0)) end)
		return true
	end

	return false
end

-- ================= TICKETS =================
local function findTickets()
	local found = {}
	pcall(function()
		local effects = WS:FindFirstChild("Effects") or WS:FindFirstChild("Effect")
		if not effects then return end
		local tickets = effects:FindFirstChild("Tickets") or effects:FindFirstChild("Ticket")
		if not tickets then return end
		local visual = tickets:FindFirstChild("Visual")
		if not visual then return end
		for _, obj in ipairs(visual:GetChildren()) do
			if obj:IsA("BasePart") or obj:IsA("Model") then table.insert(found, obj) end
		end
	end)
	return found
end

local function getTicketPos(ticket)
	if not ticket or not ticket.Parent then return nil end
	if ticket:IsA("BasePart") then return ticket.Position end
	if ticket:IsA("Model") then
		if ticket.PrimaryPart then return ticket.PrimaryPart.Position end
		local ok, cf = pcall(function() return ticket:GetBoundingBox() end)
		if ok and cf then return cf.Position end
		local ok2, pivot = pcall(function() return ticket:GetPivot() end)
		if ok2 and pivot then return pivot.Position end
	end
	return nil
end

local function tpToTicket(ticket)
	local pos = getTicketPos(ticket)
	if not pos then return false end
	local char = lp.Character
	if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return false end
	pcall(function() hrp.CFrame = CFrame.new(pos + CONFIG.tpOffset) end)
	return true
end

-- ================= ANTI AFK =================
local function ghostTap()
	if not CONFIG.antiAfkEnabled or not VirtualInputManager then return end
	local cam = workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	if vp.X <= 0 or vp.Y <= 0 then return end
	local x, y = vp.X * CONFIG.antiAfkTapPos.X, vp.Y * CONFIG.antiAfkTapPos.Y
	pcall(function() VirtualInputManager:SendTouchInput(x, y, 0, 0) end)
	task.wait(0.03)
	pcall(function() VirtualInputManager:SendTouchInput(x, y, 0, 2) end)
end

safeLoop(function()
	if not CONFIG.antiAfkEnabled then return end
	if os.clock() - lastAntiAfk >= CONFIG.antiAfkInterval then
		lastAntiAfk = os.clock()
		ghostTap()
		if CONFIG.antiAfkJumpEnabled then
			local char = lp.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			if h and h.Health > 0 then pcall(function() h.Jump = true end) end
		end
	end
end, 1)

-- ================= MAIN FARM LOOP =================
safeLoop(function()
	local now = os.clock()
	local char = lp.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local myPos = hrp.Position

	if CONFIG.spawnPartEnabled and spawnY and myPos.Y < spawnY - CONFIG.fallThreshold then
		pcall(tpToSpawn)
		return
	end

	if CONFIG.antiBotEnabled then
		if now < escapeUntil then return end
		if not isEscaping then
			local nb, dist = findNearestNextbot(myPos)
			if nb and dist <= CONFIG.nextbotDetectRadius then
				isEscaping = true
				task.spawn(function()
					pcall(escapeFromNextbot)
					escapeUntil = os.clock() + CONFIG.nextbotWaitAfterEscape
					lastEscape = os.clock()
					isEscaping = false
				end)
				return
			end
		end
	end

	if not CONFIG.farmEnabled then return end
	if now - lastFarm < CONFIG.farmInterval then return end
	lastFarm = now
	if now - lastPickupTime < CONFIG.pickupWait then return end

	local tickets = findTickets()
	if #tickets == 0 then
		if CONFIG.spawnPartEnabled and lastPickupTime > 0 and not isAtSpawnArea() then
			pcall(tpToSpawn)
			lastPickupTime = 0
		end
		totalTicketsFound = 0
		return
	end

	totalTicketsFound = #tickets
	for i, ticket in ipairs(tickets) do
		if not CONFIG.farmEnabled or not ticket or not ticket.Parent then break end
		if CONFIG.antiBotEnabled then
			local nb, d = findNearestNextbot(myPos)
			if nb and d <= CONFIG.nextbotDetectRadius then
				task.spawn(function()
					isEscaping = true
					pcall(escapeFromNextbot)
					escapeUntil = os.clock() + CONFIG.nextbotWaitAfterEscape
					lastEscape = os.clock()
					isEscaping = false
				end)
				break
			end
		end
		pcall(function() tpToTicket(ticket) end)
		task.wait(CONFIG.pickupWait)
		lastPickupTime = os.clock()
	end

	if CONFIG.spawnPartEnabled and lastPickupTime > 0 and not isAtSpawnArea() then
		pcall(tpToSpawn)
		lastPickupTime = 0
	end
end, 0.1)

-- ================= MAP / RESPAWN =================
safeLoop(function()
	local now = os.clock()
	if now - lastMapCheck < 2 then return end
	lastMapCheck = now
	local ok, sig = pcall(function()
		local s = ""
		local map = WS:FindFirstChild("Map")
		if map then s = s .. "M:" .. #map:GetChildren() end
		local pf = WS:FindFirstChild("Players")
		if pf then s = s .. "|P:" .. #pf:GetChildren() end
		return s .. "|W:" .. #WS:GetChildren()
	end)
	if not ok or not sig then return end
	if sig ~= lastMapSig then
		lastMapSig = sig
		lastFarm, totalTicketsFound = 0, 0
		if CONFIG.spawnPartEnabled then
			spawnCFrame, spawnPart, spawnY = nil, nil, nil
			task.wait(1)
			pcall(createSpawnPart)
			task.wait(0.5)
			pcall(tpToSpawn)
		end
	end
end, 2)

-- ================= JUMP / REPORTJUMPS =================
local function isTouchingJumpArea()
	local cam = workspace.CurrentCamera
	if not cam or cam.ViewportSize.X <= 0 then return false end
	local vp = cam.ViewportSize
	local xMin, xMax = vp.X * CONFIG.jumpArea.xMin, vp.X * CONFIG.jumpArea.xMax
	local yMin, yMax = vp.Y * CONFIG.jumpArea.yMin, vp.Y * CONFIG.jumpArea.yMax
	for _, pos in pairs(activeTouches) do
		if pos.X >= xMin and pos.X <= xMax and pos.Y >= yMin and pos.Y <= yMax then
			return true
		end
	end
	return false
end

local function forceJump()
	if not hum or hum.Health <= 0 then return false end
	if hum.FloorMaterial == Enum.Material.Air then return false end
	pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
	if ReportJumps then
		jumpCounter = jumpCounter + 1
		pcall(function() ReportJumps:FireServer(jumpCounter) end)
	end
	return true
end

UserInputService.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		activeTouches[input] = input.Position
		if isTouchingJumpArea() then
			isHoldingJumpButton = true
			State.IsHoldingJump = true
		end
	end
end)
UserInputService.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		activeTouches[input] = input.Position
		isHoldingJumpButton = isTouchingJumpArea()
		State.IsHoldingJump = isHoldingJumpButton
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch then
		activeTouches[input] = nil
		isHoldingJumpButton = isTouchingJumpArea()
		State.IsHoldingJump = isHoldingJumpButton
	end
end)

local function hookCharacter(char)
	local h = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	if not h or not root then return end
	hum = h
	jumpCounter = 1
	lastJumpTime = 0
	justLanded = false
	if State.ValueSpeed then
		pcall(function() h.WalkSpeed = State.ValueSpeed end)
	end
	pcall(function()
		h.StateChanged:Connect(function(_, newState)
			if newState == Enum.HumanoidStateType.Landed then
				justLanded = true
				landedAt = os.clock()
			end
		end)
	end)
end

lp.CharacterAdded:Connect(function(char)
	task.wait(0.5)
	hookCharacter(char)
	lastFarm, totalTicketsFound, lastEscape, lastRevive = 0, 0, 0, 0
	isEscaping, escapeUntil, lastPickupTime, lastAntiAfk = false, 0, 0, 0
	cachedHealBtn, lastClick = nil, 0
	bhopLandedFlag = false
	if CONFIG.spawnPartEnabled then
		spawnCFrame, spawnPart, spawnY = nil, nil, nil
		pcall(createSpawnPart)
		pcall(tpToSpawn)
	end
	pcall(function()
		local gameFolder = WS:FindFirstChild("Game")
		local settings = gameFolder and gameFolder:FindFirstChild("Settings")
		if settings then settings:SetAttribute("ReviveTime", CONFIG.reviveTimeValue) end
	end)
	if CONFIG.jumpPowerEnabled then
		local h = char:FindFirstChildOfClass("Humanoid")
		if h then pcall(function() h.UseJumpPower = true; h.JumpPower = CONFIG.jumpPowerValue end) end
	end
end)
if lp.Character then hookCharacter(lp.Character) end

-- ================= HEARTBEAT LOOP =================
RunService.Heartbeat:Connect(function()
	local now = os.clock()

	if CONFIG.holdJumpEnabled and hum and hum.Health > 0 then
		local onGround = hum.FloorMaterial ~= Enum.Material.Air
		if onGround then
			if not bhopLandedFlag then
				if now - lastJumpTime >= CONFIG.minJumpInterval then
					if forceJump() then
						lastJumpTime = now
						bhopLandedFlag = true
					end
				end
			end
		else
			bhopLandedFlag = false
		end
	end

	if CONFIG.holdJumpButtonEnabled and hum and hum.Health > 0 then
		if isHoldingJumpButton and justLanded and (now - landedAt) >= CONFIG.landedDelay then
			if now - lastJumpTime >= CONFIG.minJumpInterval then
				if forceJump() then
					lastJumpTime = now
					justLanded = false
				end
			end
		end
	end
end)

-- ================= VISUAL: LIGHTING =================
applyNightSky = function()
	if not CONFIG.nightSkyEnabled then return end
	pcall(function()
		if Lighting.ClockTime ~= 0 then Lighting.ClockTime = 0 end
		if Lighting.GeographicLatitude ~= 0 then Lighting.GeographicLatitude = 0 end
		Lighting.ColorShift_Bottom = Color3.fromRGB(0, 0, 0)
		Lighting.ColorShift_Top = Color3.fromRGB(0, 0, 0)
	end)
end

applyFullbright = function()
	if not CONFIG.fullbrightEnabled then return end
	pcall(function()
		if Lighting.Brightness ~= 1.2 then Lighting.Brightness = 1.2 end
		Lighting.Ambient = Color3.fromRGB(140, 140, 150)
		Lighting.OutdoorAmbient = Color3.fromRGB(160, 160, 170)
		Lighting.ExposureCompensation = 0.4
		Lighting.GlobalShadows = false
	end)
end

applyNoFog = function()
	if not CONFIG.noFogEnabled then return end
	pcall(function()
		if Lighting.FogEnd ~= 100000 then Lighting.FogEnd = 100000 end
		if Lighting.FogStart ~= 0 then Lighting.FogStart = 0 end
		Lighting.FogColor = Color3.fromRGB(255, 255, 255)
	end)
end

RunService.Heartbeat:Connect(function()
	pcall(applyFullbright)
	pcall(applyNoFog)
	pcall(applyNightSky)
end)

-- ================= VISUAL: NO PARTICLES =================
local PARTICLE_CLASSES = {
	ParticleEmitter = true, Fire = true, Smoke = true, Sparkles = true,
	Beam = true, Trail = true, Explosion = true, Atmosphere = true,
	Clouds = true, BlurEffect = true,
}

hideAllParticles = function()
	pcall(function()
		local function removeParticles(container)
			if not container then return end
			for _, obj in ipairs(container:GetDescendants()) do
				if PARTICLE_CLASSES[obj.ClassName] then
					if originalParticles[obj] == nil then originalParticles[obj] = true end
					pcall(function() obj.Enabled = false end)
				end
			end
		end
		removeParticles(WS)
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr.Character then removeParticles(plr.Character) end
		end
	end)
end

restoreAllParticles = function()
	pcall(function()
		for obj in pairs(originalParticles) do
			if obj and obj.Parent then pcall(function() obj.Enabled = true end) end
		end
	end)
end

safeLoop(function()
	if CONFIG.noParticlesEnabled then pcall(hideAllParticles) end
end, 2)

-- ================= FPS BOOSTER =================
applyFpsBooster = function()
	pcall(function()
		if settings and settings().Rendering then
			originalQualityLevel = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end
	end)
	pcall(function()
		Lighting.GlobalShadows = false
		Lighting.Brightness = 1
	end)
	pcall(function()
		for _, obj in ipairs(WS:GetDescendants()) do
			if obj:IsA("Light") or obj:IsA("SurfaceLight") or obj:IsA("SpotLight") or obj:IsA("PointLight") then
				obj.Enabled = false
			end
		end
	end)
	pcall(function()
		if setfpscap then setfpscap(60) end
	end)
end

restoreFpsBooster = function()
	pcall(function()
		if settings and settings().Rendering and originalQualityLevel then
			settings().Rendering.QualityLevel = originalQualityLevel
		end
	end)
	pcall(function()
		Lighting.GlobalShadows = true
		Lighting.Brightness = 1.2
	end)
	pcall(function()
		for _, obj in ipairs(WS:GetDescendants()) do
			if obj:IsA("Light") or obj:IsA("SurfaceLight") or obj:IsA("SpotLight") or obj:IsA("PointLight") then
				obj.Enabled = true
			end
		end
	end)
	pcall(function()
		if setfpscap then setfpscap(0) end
	end)
end

-- ================= NO TEXTURE =================
applyNoTexture = function()
	pcall(function()
		local map = WS:FindFirstChild("Map")
		if not map then return end
		for _, obj in ipairs(map:GetDescendants()) do
			if obj:IsA("BasePart") then
				if originalMaterials[obj] == nil then
					originalMaterials[obj] = obj.Material
				end
				pcall(function()
					obj.Material = Enum.Material.SmoothPlastic
				end)
			end
		end
	end)
end

restoreTextures = function()
	pcall(function()
		for obj, mat in pairs(originalMaterials) do
			if obj and obj.Parent then
				pcall(function() obj.Material = mat end)
			end
		end
		table.clear(originalMaterials)
	end)
end

-- ================= SAFEZONE ESP =================
local function updateSafeZoneEsp()
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then return end
	local sg = pg:FindFirstChild("AtomicSafeZone_ESP")
	if not CONFIG.safeZoneEspEnabled then
		if sg then pcall(function() sg:Destroy() end) end
		return
	end
	if not sg then
		sg = Instance.new("ScreenGui")
		sg.Name = "AtomicSafeZone_ESP"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 9997
		sg.Parent = pg
	end

	local seen = {}
	local parts = {}
	pcall(function()
		local map = WS:FindFirstChild("Map")
		if not map then return end
		local folder = map:FindFirstChild("SafeZones")
		if folder then
			for _, obj in ipairs(folder:GetDescendants()) do
				if obj:IsA("BasePart") then
					if not seen[obj] then
						seen[obj] = true
						table.insert(parts, obj)
					end
				end
			end
		end
		for _, obj in ipairs(map:GetDescendants()) do
			if obj:IsA("BasePart") and not seen[obj] then
				local nm = obj.Name
				if nm and nm:lower():find("safezone") then
					seen[obj] = true
					table.insert(parts, obj)
				end
			end
		end
	end)

	local myChar = lp.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local myPos = myRoot and myRoot.Position

	for _, part in ipairs(parts) do
		local bb = part:FindFirstChild("SafeZoneESP_Billboard")
		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = "SafeZoneESP_Billboard"
			bb.AlwaysOnTop = true
			bb.Size = UDim2.new(0, 160, 0, 40)
			bb.StudsOffset = Vector3.new(0, 3, 0)
			bb.Adornee = part
			bb.Parent = part

			local lbl = Instance.new("TextLabel")
			lbl.Name = "SZLabel"
			lbl.Size = UDim2.new(1, 0, 0, 24)
			lbl.BackgroundTransparency = 1
			lbl.Text = "🛡 SAFE ZONE"
			lbl.TextColor3 = CONFIG.safeZoneEspColor
			lbl.TextStrokeTransparency = 0.15
			lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			lbl.Font = Enum.Font.GothamBlack
			lbl.TextSize = 14
			lbl.Parent = bb

			local distLbl = Instance.new("TextLabel")
			distLbl.Name = "SZDist"
			distLbl.Size = UDim2.new(1, 0, 0, 16)
			distLbl.Position = UDim2.new(0, 0, 0, 24)
			distLbl.BackgroundTransparency = 1
			distLbl.Text = ""
			distLbl.TextColor3 = CONFIG.safeZoneEspColor
			distLbl.TextStrokeTransparency = 0.2
			distLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			distLbl.Font = Enum.Font.GothamBold
			distLbl.TextSize = 12
			distLbl.Parent = bb
		else
			local lbl = bb:FindFirstChild("SZLabel")
			local distLbl = bb:FindFirstChild("SZDist")
			if lbl then lbl.TextColor3 = CONFIG.safeZoneEspColor end
			if distLbl then
				distLbl.TextColor3 = CONFIG.safeZoneEspColor
				if myPos then
					local d = math.floor((part.Position - myPos).Magnitude + 0.5)
					distLbl.Text = "[" .. d .. "m]"
				end
			end
		end
	end
end

safeLoop(function()
	pcall(updateSafeZoneEsp)
end, 0.3)

-- ================= VISUAL: ESP PLAYER =================
local MAX_DISTANCE = 5000

local function isPlayerDowned(plr)
	if not plr then return false end
	local ok, result = pcall(function()
		local char = plr.Character
		if not char or not char.Parent then return false end
		local h = char:FindFirstChildOfClass("Humanoid")
		if not h or h.Health <= 0 then return true end
		local ok1, v1 = pcall(function() return plr:GetAttribute("Downed") end)
		if ok1 and v1 == true then return true end
		local ok2, v2 = pcall(function() return char:GetAttribute("Downed") end)
		if ok2 and v2 == true then return true end
		return false
	end)
	return ok and result or false
end

local function ensurePlayerBillboard(char)
	if not char or not char.Parent then return false, nil, nil, nil end
	return pcall(function()
		local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
		if not root or not root.Parent then return nil, nil, nil end
		local bb = root:FindFirstChild("PlayerESP_Billboard")
		local nameLbl, downedLbl
		if bb and not bb:IsA("BillboardGui") then
			pcall(function() bb:Destroy() end)
			bb = nil
		end
		if not bb then
			bb = Instance.new("BillboardGui")
			bb.Name = "PlayerESP_Billboard"
			bb.AlwaysOnTop = true
			bb.Size = UDim2.new(0, 140, 0, 34)
			bb.StudsOffset = Vector3.new(0, 3, 0)
			bb.MaxDistance = MAX_DISTANCE
			bb.ResetOnSpawn = false
			bb.Adornee = root
			bb.Parent = root

			downedLbl = Instance.new("TextLabel")
			downedLbl.Name = "DownedLabel"
			downedLbl.Size = UDim2.new(1, 0, 0, 18)
			downedLbl.BackgroundTransparency = 1
			downedLbl.Text = "IS DOWNED"
			downedLbl.TextColor3 = CONFIG.espDownedColor
			downedLbl.TextStrokeTransparency = 0.2
			downedLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			downedLbl.Font = Enum.Font.GothamBlack
			downedLbl.TextSize = 13
			downedLbl.Visible = false
			downedLbl.Parent = bb

			nameLbl = Instance.new("TextLabel")
			nameLbl.Name = "DisplayName"
			nameLbl.Size = UDim2.new(1, 0, 0, 16)
			nameLbl.Position = UDim2.new(0, 0, 0, 18)
			nameLbl.BackgroundTransparency = 1
			nameLbl.Text = ""
			nameLbl.TextColor3 = CONFIG.espAliveColor
			nameLbl.TextStrokeTransparency = 0.3
			nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
			nameLbl.Font = Enum.Font.GothamBold
			nameLbl.TextSize = 13
			nameLbl.Parent = bb
		else
			nameLbl = bb:FindFirstChild("DisplayName")
			downedLbl = bb:FindFirstChild("DownedLabel")
		end
		return bb, nameLbl, downedLbl
	end)
end

-- ================= NEXTBOT ESP =================
local function ensureNextbotBillboard(model)
	if not model or not model.Parent then return nil, nil, nil end
	local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head") or model:FindFirstChildWhichIsA("BasePart")
	if not root or not root.Parent then return nil, nil, nil end

	local bb = root:FindFirstChild("NextbotESP_Billboard")
	local headerLbl, nameLbl
	if bb and not bb:IsA("BillboardGui") then
		pcall(function() bb:Destroy() end)
		bb = nil
	end
	if not bb then
		bb = Instance.new("BillboardGui")
		bb.Name = "NextbotESP_Billboard"
		bb.AlwaysOnTop = true
		bb.Size = UDim2.new(0, 200, 0, 40)
		bb.StudsOffset = Vector3.new(0, 4, 0)
		bb.MaxDistance = MAX_DISTANCE
		bb.ResetOnSpawn = false
		bb.Adornee = root
		bb.Parent = root

		headerLbl = Instance.new("TextLabel")
		headerLbl.Name = "NextbotHeader"
		headerLbl.Size = UDim2.new(1, 0, 0, 14)
		headerLbl.BackgroundTransparency = 1
		headerLbl.Text = "Nextbot! ⚠️"
		headerLbl.TextColor3 = Color3.fromRGB(255, 60, 60)
		headerLbl.TextStrokeTransparency = 0.15
		headerLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		headerLbl.Font = Enum.Font.GothamBlack
		headerLbl.TextSize = 12
		headerLbl.Parent = bb

		nameLbl = Instance.new("TextLabel")
		nameLbl.Name = "NextbotLine"
		nameLbl.Size = UDim2.new(1, 0, 0, 18)
		nameLbl.Position = UDim2.new(0, 0, 0, 16)
		nameLbl.BackgroundTransparency = 1
		nameLbl.Text = ""
		nameLbl.TextColor3 = CONFIG.nextbotEspColor
		nameLbl.TextStrokeTransparency = 0.15
		nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
		nameLbl.Font = Enum.Font.GothamBlack
		nameLbl.TextSize = 14
		nameLbl.Parent = bb
	else
		headerLbl = bb:FindFirstChild("NextbotHeader")
		nameLbl = bb:FindFirstChild("NextbotLine")
	end
	return bb, headerLbl, nameLbl
end

local function updateNextbotEsp()
	if not CONFIG.nextbotEspEnabled then
		pcall(function()
			local playersFolder = WS:FindFirstChild("Players")
			if not playersFolder then return end
			for _, obj in ipairs(playersFolder:GetChildren()) do
				if isNextbot(obj) then
					local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
					local bb = root and root:FindFirstChild("NextbotESP_Billboard")
					if bb then pcall(function() bb:Destroy() end) end
				end
			end
		end)
		return
	end

	local myChar = lp.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local myPos = myRoot and myRoot.Position

	pcall(function()
		local playersFolder = WS:FindFirstChild("Players")
		if not playersFolder then return end
		for _, obj in ipairs(playersFolder:GetChildren()) do
			if isNextbot(obj) then
				local bb, headerLbl, nameLbl = ensureNextbotBillboard(obj)
				if bb and headerLbl and nameLbl then
					if headerLbl.Text ~= "Nextbot! ⚠️" then
						headerLbl.Text = "Nextbot! ⚠️"
					end
					headerLbl.TextColor3 = CONFIG.nextbotEspColor

					local nm = obj.Name
					if not nm or nm == "" then nm = "Unknown" end
					local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
					local distText = "[?m]"
					if myPos and root then
						local d = math.floor((root.Position - myPos).Magnitude + 0.5)
						distText = string.format("[%dm]", d)
					end
					local line = string.format('"%s" %s', nm, distText)
					if nameLbl.Text ~= line then
						nameLbl.Text = line
					end
					nameLbl.TextColor3 = CONFIG.nextbotEspColor
				end
			end
		end
	end)
end

safeLoop(function()
	pcall(updateNextbotEsp)
end, 0.2)

-- ================= NEXTBOT WARNING NOTIFY =================
safeLoop(function()
	if not CONFIG.nextbotWarnNotifyEnabled then return end
	local char = lp.Character
	if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local myPos = hrp.Position

	pcall(function()
		local playersFolder = WS:FindFirstChild("Players")
		if not playersFolder then return end
		local now = os.clock()

		for _, obj in ipairs(playersFolder:GetChildren()) do
			if isNextbot(obj) then
				local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
				if root then
					local dist = (root.Position - myPos).Magnitude
					if dist <= CONFIG.nextbotWarnRadius then
						local hum2 = obj:FindFirstChildOfClass("Humanoid")
						local approaching = true
						if hum2 then
							local move = hum2.MoveDirection
							if move and move.Magnitude > 0.05 then
								local toMe = (myPos - root.Position)
								if toMe.Magnitude > 0.1 then
									toMe = toMe.Unit
									approaching = (move:Dot(toMe) > 0)
								end
							end
						end
						local lastWarn = nextbotWarnCooldown[obj] or 0
						if approaching and (now - lastWarn) >= NEXTBOT_WARN_COOLDOWN then
							nextbotWarnCooldown[obj] = now
							notify("Warning!", "Nextbot is approaching you! (" .. tostring(math.floor(dist)) .. "m away)", 3)
						end
					end
				end
			end
		end
	end)
end, 0.5)

-- ================= PLAYER ESP CONT =================
local function ensureTracer(player)
	if not CONFIG.tracerEspEnabled then return nil end
	local cam = workspace.CurrentCamera
	if not cam then return nil end
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then return nil end

	local sg = pg:FindFirstChild("AtomicESP_Extras")
	if not sg then
		sg = Instance.new("ScreenGui")
		sg.Name = "AtomicESP_Extras"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 9998
		sg.Parent = pg
	end

	local key = "Tracer_" .. player.Name
	local line = sg:FindFirstChild(key)
	if not line then
		line = Instance.new("Frame")
		line.Name = key
		line.BackgroundColor3 = CONFIG.tracerColor
		line.BorderSizePixel = 0
		line.AnchorPoint = Vector2.new(0.5, 1)
		line.Parent = sg
	end
	return line
end

local function ensureBox(player)
	if not CONFIG.boxEspEnabled then return nil end
	local pg = lp:FindFirstChild("PlayerGui")
	if not pg then return nil end

	local sg = pg:FindFirstChild("AtomicESP_Extras")
	if not sg then
		sg = Instance.new("ScreenGui")
		sg.Name = "AtomicESP_Extras"
		sg.ResetOnSpawn = false
		sg.IgnoreGuiInset = true
		sg.DisplayOrder = 9998
		sg.Parent = pg
	end

	local key = "Box_" .. player.Name
	local box = sg:FindFirstChild(key)
	if not box then
		box = Instance.new("Frame")
		box.Name = key
		box.BackgroundColor3 = CONFIG.boxColor
		box.BackgroundTransparency = CONFIG.boxTransparency
		box.BorderSizePixel = 0
		box.AnchorPoint = Vector2.new(0.5, 0.5)
		box.Parent = sg

		local stroke = Instance.new("UIStroke")
		stroke.Name = "BoxStroke"
		stroke.Color = CONFIG.boxColor
		stroke.Thickness = CONFIG.boxThickness
		stroke.Parent = box
	end
	return box
end

local function updateTracer(player, char)
	if not CONFIG.tracerEspEnabled then return end
	local cam = workspace.CurrentCamera
	local pg = lp:FindFirstChild("PlayerGui")
	local sg = pg and pg:FindFirstChild("AtomicESP_Extras")
	if not cam or not sg then return end

	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
	if not root then return end

	local pos, onScreen = cam:WorldToViewportPoint(root.Position)
	if not onScreen then
		local old = sg:FindFirstChild("Tracer_" .. player.Name)
		if old then old.Visible = false end
		return
	end

	local vp = cam.ViewportSize
	local startX = vp.X * 0.5
	local startY = vp.Y
	local dx = pos.X - startX
	local dy = pos.Y - startY
	local dist = math.sqrt(dx * dx + dy * dy)
	local angle = math.atan2(dy, dx)

	local line = ensureTracer(player)
	if not line then return end
	line.Visible = true
	line.BackgroundColor3 = CONFIG.tracerColor
	line.Size = UDim2.new(0, dist, 0, CONFIG.tracerThickness)
	line.Position = UDim2.new(0, startX, 0, startY)
	line.Rotation = math.deg(angle)
end

local function updateBox(player, char)
	if not CONFIG.boxEspEnabled then return end
	local cam = workspace.CurrentCamera
	if not cam then return end

	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
	if not root then return end
	local pos, onScreen = cam:WorldToViewportPoint(root.Position)
	if not onScreen then
		local pg = lp:FindFirstChild("PlayerGui")
		local sg = pg and pg:FindFirstChild("AtomicESP_Extras")
		local old = sg and sg:FindFirstChild("Box_" .. player.Name)
		if old then old.Visible = false end
		return
	end

	local head = char:FindFirstChild("Head")
	local topPart = head or root
	local bottomPos = root.Position - Vector3.new(0, 3, 0)
	local topPos = topPart.Position + Vector3.new(0, 0.5, 0)
	local topScreen = cam:WorldToViewportPoint(topPos)
	local bottomScreen = cam:WorldToViewportPoint(bottomPos)
	if not topScreen or not bottomScreen then return end

	local boxHeight = math.abs(bottomScreen.Y - topScreen.Y)
	local boxWidth = boxHeight * 0.6
	local centerY = (topScreen.Y + bottomScreen.Y) / 2

	local box = ensureBox(player)
	if not box then return end
	box.Visible = true
	box.BackgroundColor3 = CONFIG.boxColor
	box.BackgroundTransparency = CONFIG.boxTransparency
	box.Size = UDim2.new(0, boxWidth, 0, boxHeight)
	box.Position = UDim2.new(0, pos.X, 0, centerY)
	local stroke = box:FindFirstChild("BoxStroke")
	if stroke then
		stroke.Color = CONFIG.boxColor
		stroke.Thickness = CONFIG.boxThickness
	end
end

local function updateDistance(player, char, nameLbl)
	if not CONFIG.distanceEspEnabled then return end
	local cam = workspace.CurrentCamera
	local myChar = lp.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local theirRoot = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
	if not cam or not myRoot or not theirRoot then return end
	local dist = (myRoot.Position - theirRoot.Position).Magnitude
	nameLbl.Text = string.format("%s [%dm]", nameLbl.Text:gsub("%s*%[%d+m%]$", ""), math.floor(dist))
end

updateAllPlayerEsp = function()
	if not CONFIG.playerEspEnabled and not CONFIG.tracerEspEnabled and not CONFIG.boxEspEnabled and not CONFIG.distanceEspEnabled then
		pcall(function()
			for char, data in pairs(playerEspChars) do
				if data.billboard and data.billboard.Parent then pcall(function() data.billboard:Destroy() end) end
			end
			playerEspChars = {}
			local pg = lp:FindFirstChild("PlayerGui")
			local sg = pg and pg:FindFirstChild("AtomicESP_Extras")
			if sg then sg:Destroy() end
		end)
		return
	end

	pcall(function()
		local activeChars = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= lp then
				pcall(function()
					local char = plr.Character
					if not char or not char.Parent then return end
					activeChars[char] = true
					local downed = isPlayerDowned(plr)
					if CONFIG.playerEspEnabled then
						local ok, bb, nameLbl, downedLbl = ensurePlayerBillboard(char)
						if ok and bb and nameLbl and downedLbl and nameLbl.Parent and downedLbl.Parent then
							nameLbl.Text = (plr.DisplayName and plr.DisplayName ~= "") and plr.DisplayName or plr.Name
							nameLbl.TextColor3 = downed and CONFIG.espDownedColor or CONFIG.espAliveColor
							downedLbl.TextColor3 = CONFIG.espDownedColor
							downedLbl.Visible = downed
							if CONFIG.distanceEspEnabled then
								updateDistance(plr, char, nameLbl)
							end
							playerEspChars[char] = { billboard = bb }
						end
					end
					if CONFIG.tracerEspEnabled then updateTracer(plr, char) end
					if CONFIG.boxEspEnabled then updateBox(plr, char) end
				end)
			end
		end
		for char, data in pairs(playerEspChars) do
			if not activeChars[char] or not char or not char.Parent then
				if data.billboard and data.billboard.Parent then pcall(function() data.billboard:Destroy() end) end
				playerEspChars[char] = nil
			end
		end
		local pg = lp:FindFirstChild("PlayerGui")
		local sg = pg and pg:FindFirstChild("AtomicESP_Extras")
		if sg then
			for _, obj in ipairs(sg:GetChildren()) do
				local parentName = string.match(obj.Name, "_" .. "(.+)$") or ""
				local player = Players:FindFirstChild(parentName)
				if not player or not player.Character then
					pcall(function() obj:Destroy() end)
				end
			end
		end
	end)
end

safeLoop(function()
	if CONFIG.playerEspEnabled or CONFIG.tracerEspEnabled or CONFIG.boxEspEnabled or CONFIG.distanceEspEnabled then
		pcall(updateAllPlayerEsp)
	end
end, 0.1)

-- ================= AUTO REVIVE HEALICON =================
local function findHealIcon()
	if cachedHealBtn and cachedHealBtn.Parent and cachedHealBtn.Visible then return cachedHealBtn end
	local ok, found = pcall(function()
		local pg = lp:FindFirstChild("PlayerGui")
		local game = pg and pg:FindFirstChild("Game")
		local hud = game and game:FindFirstChild("HUD")
		local mobile = hud and hud:FindFirstChild("Mobile")
		local center = mobile and mobile:FindFirstChild("Center")
		local interact = center and center:FindFirstChild("Interact")
		local interact2 = interact and interact:FindFirstChild("Interact")
		local heal = interact2 and interact2:FindFirstChild("HealIcon")
		if heal and heal:IsA("GuiButton") and heal.Visible then
			cachedHealBtn = heal
			return heal
		end
		return nil
	end)
	return ok and found or nil
end

local function clickHealButton(btn)
	if not btn or not btn.Parent then return false end
	return pcall(function()
		if btn:IsA("GuiObject") and btn.Visible == false then return end
		if btn:IsA("GuiButton") then pcall(function() btn.Active = true end) end
		if type(firesignal) == "function" then
			pcall(function() firesignal(btn.MouseButton1Click) end)
			pcall(function() firesignal(btn.Activated) end)
		end
	end)
end

safeLoop(function()
	if not CONFIG.autoReviveEnabled then return end
	local now = os.clock()
	if now - lastClick < CONFIG.clickCooldown then return end
	local btn = findHealIcon()
	if not btn then return end
	lastClick = now
	clickHealButton(btn)
end, 0.1)

-- ================= MOVEMENT: INFINITE SLIDE =================
pcall(function()
	getgenv().NeoInfSlide = CONFIG.infSlideEnabled
	getgenv().NeoInfSlideBoost = CONFIG.infSlideBoost
	local DEFAULT_FRICTION = 5
	local lastFriction = nil
	local movementHooked, movementOldUpdate = false, nil

	local function movementValueSet(movementType, value)
		if type(firesignal) ~= "function" then return end
		pcall(function()
			local character = lp.Character
			if not character then return end
			local tag = character:GetAttribute("Tag")
			if not tag then return end
			local remote = getgenv().NeoEventsProxy and getgenv().NeoEventsProxy.CharacterTask
			if not remote then return end
			firesignal(remote.OnClientEvent, tag, "ModifyMovement", { movementType, value })
		end)
	end

	local function movementStep(self)
		if not self then return end
		local state = self.State
		local desiredFriction = nil
		if (state == "Slide" or state == "EmotingSlide" or state == "CarrySlide") and getgenv().NeoInfSlide then
			desiredFriction = -(tonumber(getgenv().NeoInfSlideBoost) or 6.5)
		end
		if desiredFriction ~= lastFriction then
			movementValueSet("Friction", desiredFriction ~= nil and desiredFriction or DEFAULT_FRICTION)
			lastFriction = desiredFriction
		end
	end

	local function movementEnsureHook()
		if movementHooked then return true end
		local ok, Movement = pcall(function()
			return require(ReplicatedStorage.Objects.Game.Character.Client.Movement)
		end)
		if not ok or type(Movement) ~= "table" or Movement.Update == nil then return false end
		if movementOldUpdate then return true end
		movementOldUpdate = Movement.Update
		Movement.Update = function(self, ...)
			pcall(movementOldUpdate, self, ...)
			pcall(movementStep, self)
		end
		movementHooked = true
		return true
	end

	getgenv().NeoRemoteCache = getgenv().NeoRemoteCache or {}
	getgenv().NeoRemote = function(name)
		local c = getgenv().NeoRemoteCache[name]
		if c and c.Parent then return c end
		for _, rootName in ipairs({"Remotes", "Events"}) do
			local root = ReplicatedStorage:FindFirstChild(rootName)
			if root then
				local r = root:FindFirstChild(name, true)
				if r then getgenv().NeoRemoteCache[name] = r; return r end
			end
		end
		return nil
	end
	getgenv().NeoEventsProxy = setmetatable({}, {
		__index = function(_, k)
			if k == "FindFirstChild" then return function(_, n) return getgenv().NeoRemote(n) end end
			if k == "WaitForChild" then return function(_, n) return getgenv().NeoRemote(n) end end
			return getgenv().NeoRemote(k)
		end
	})

	pcall(function()
		task.spawn(function()
			task.wait(1)
			movementEnsureHook()
		end)
	end)

	pcall(function()
		lp.CharacterAdded:Connect(function()
			lastFriction = nil
			task.wait(0.5)
			pcall(function() movementEnsureHook() end)
		end)
	end)
end)

-- ================= TAB: MISC =================
-- 1. AVATAR CHANGE
do
    local AvatarSection = MischTab:Section({ Title = "Avatar Change", Side = "Left", Collapsed = false })
    local AvatarUsername = ""

    AvatarSection:Input({
        Title = "Username",
        Placeholder = "Enter Roblox username...",
        ClearTextOnFocus = false,
        Callback = function(value)
            AvatarUsername = tostring(value or ""):match("^%s*(.-)%s*$")
        end
    })

    local function SetAvatarStatus(msg)
        notify("Avatar", msg, 3)
    end

    local function GetAvatarVisualHumanoid()
        local rigsFolder = WS:FindFirstChild("Rigs")
        local visualRig = rigsFolder and rigsFolder:FindFirstChild(lp.Name)
        local humanoid = visualRig and visualRig:FindFirstChildOfClass("Humanoid")
        return visualRig, humanoid
    end

    local function ApplyAvatarByUsername()
        if AvatarUsername == "" then
            SetAvatarStatus("Enter a username first.")
            return
        end

        local visualRig, visualHumanoid = GetAvatarVisualHumanoid()
        if not visualRig or not visualHumanoid then
            SetAvatarStatus("Visual R6 rig not found.")
            return
        end

        if visualHumanoid.RigType ~= Enum.HumanoidRigType.R6 then
            SetAvatarStatus("Rig is not R6.")
            return
        end

        SetAvatarStatus("Loading avatar " .. AvatarUsername .. "...")

        local okUser, userIdOrError = pcall(function()
            return Players:GetUserIdFromNameAsync(AvatarUsername)
        end)
        if not okUser then
            SetAvatarStatus("User not found.")
            return
        end

        local okDesc, descriptionOrError = pcall(function()
            return Players:GetHumanoidDescriptionFromUserId(userIdOrError)
        end)
        if not okDesc then
            SetAvatarStatus("Failed to load avatar description.")
            return
        end

        local camera = workspace.CurrentCamera
        local oldCameraType = camera and camera.CameraType
        local oldCameraSubject = camera and camera.CameraSubject
        local oldCameraCFrame = camera and camera.CFrame
        local oldCameraFocus = camera and camera.Focus
        local oldFov = camera and camera.FieldOfView

        pcall(function()
            if camera then
                camera.CameraType = Enum.CameraType.Scriptable
            end
        end)

        local okApply, applyError = pcall(function()
            visualHumanoid:ApplyDescriptionReset(descriptionOrError)
        end)

        if not okApply then
            pcall(function()
                if camera then
                    if oldCameraCFrame then camera.CFrame = oldCameraCFrame end
                    if oldCameraFocus then camera.Focus = oldCameraFocus end
                    if oldFov then camera.FieldOfView = oldFov end
                    if oldCameraSubject and oldCameraSubject.Parent then
                        camera.CameraSubject = oldCameraSubject
                    end
                    camera.CameraType = oldCameraType or Enum.CameraType.Custom
                end
            end)
            SetAvatarStatus("Failed to apply avatar.")
            return
        end

        task.wait(0.1)
        local _, newVisualHumanoid = GetAvatarVisualHumanoid()

        pcall(function()
            if camera then
                if oldCameraCFrame then camera.CFrame = oldCameraCFrame end
                if oldCameraFocus then camera.Focus = oldCameraFocus end
                if oldFov then camera.FieldOfView = oldFov end

                if newVisualHumanoid and newVisualHumanoid.Parent and newVisualHumanoid.RootPart then
                    camera.CameraSubject = newVisualHumanoid
                elseif oldCameraSubject and oldCameraSubject.Parent then
                    camera.CameraSubject = oldCameraSubject
                else
                    local localHum = lp.Character and lp.Character:FindFirstChildOfClass("Humanoid")
                    if localHum then camera.CameraSubject = localHum end
                end
                camera.CameraType = oldCameraType or Enum.CameraType.Custom
            end
        end)

        SetAvatarStatus("Avatar " .. AvatarUsername .. " applied!")
    end

    AvatarSection:Button({
        Title = "Apply Avatar",
        Justify = "Center",
        Callback = ApplyAvatarByUsername
    })
end

-- ============================================================
-- 2. GAME TIMER HUD
-- ============================================================
do
    local TimerSection = MischTab:Section({ Title = "Game Timer HUD", Side = "Left", Collapsed = false })

    local timerForceOn = false
    local renderConn = nil
    local timeEventConn = nil
    local lastForce = 0
    local FORCE_INTERVAL = 0.001

    local currentSeconds = 0
    local lastTickClock = os.clock()
    local serverTimeReceived = false
    local lastRoundSig = nil

    local ROUND_CONTAINER_NAMES = {
        RoundTimer = true,
        IngameRoundTimer = true,
        IntermissionTimer = true,
    }

    local cachedStateSvc, stateSvcTriedAt = nil, 0
    local function getStateSvc()
        if cachedStateSvc then return cachedStateSvc end
        local now = os.clock()
        if now - stateSvcTriedAt < 2 then return nil end
        stateSvcTriedAt = now
        local ok, svc = pcall(function()
            local rs = ReplicatedStorage
            local services = rs and rs:FindFirstChild("Services")
            local data = services and services:FindFirstChild("Data")
            local mod = data and data:FindFirstChild("ServerStateRegistryService")
            if not mod then return nil end
            return require(mod)
        end)
        if ok and svc then cachedStateSvc = svc end
        return cachedStateSvc
    end

    local function findTimeRemote()
        local ok, r = pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            if not remotes then return nil end
            local registry = remotes:FindFirstChild("Registry")
            if not registry then return nil end
            return registry:FindFirstChild("UpdateServerStateRegistryUnreliable", true)
        end)
        if ok then return r end
        return nil
    end

    local function formatTime(sec)
        sec = math.max(0, math.floor(tonumber(sec) or 0))
        return string.format("%d:%02d", math.floor(sec / 60), sec % 60)
    end

    local function isRealTimerLabel(obj)
        if not obj or not obj:IsA("TextLabel") then return false end
        if obj.Name ~= "Timer" then return false end
        local p = obj
        for _ = 1, 5 do
            p = p.Parent
            if not p then return false end
            if p.Name == "IngameRoundTimer" or p.Name == "RoundTimer" or p.Name == "IntermissionTimer" then
                return true
            end
            if p.Name == "Round" or p.Name == "GameHud" then return false end
        end
        return false
    end

    local function forceContainerVisible(container)
        if not container then return end
        pcall(function()
            if container:IsA("GuiObject") and container.Visible ~= true then
                container.Visible = true
            end
        end)
    end

    local function forceTimerNode(label)
        if not isRealTimerLabel(label) then return end
        pcall(function()
            if label.Visible ~= true then label.Visible = true end
            if not serverTimeReceived then
                local formatted = formatTime(currentSeconds)
                if label.Text ~= formatted then
                    label.Text = formatted
                end
            end
        end)
        local p = label.Parent
        local guard = 0
        while p and guard < 4 do
            if ROUND_CONTAINER_NAMES[p.Name] then
                forceContainerVisible(p)
            elseif p.Name == "Round" or p.Name == "GameHud" then
                break
            end
            p = p.Parent
            guard = guard + 1
        end
    end

    local function scanAndForceTimers()
        local pg = lp:FindFirstChild("PlayerGui")
        if not pg then return 0 end
        local n = 0
        local gameHud = pg:FindFirstChild("GameHud")
        local scanRoot = (gameHud and gameHud:FindFirstChild("Round")) or pg
        for _, d in ipairs(scanRoot:GetDescendants()) do
            if isRealTimerLabel(d) then
                forceTimerNode(d)
                n = n + 1
            end
        end
        return n
    end

    local function readServerTime()
        local svc = getStateSvc()
        if svc then
            local ok, t = pcall(function() return svc:Get("Time") end)
            if ok and type(t) == "number" then return t end
            local ok2, t2 = pcall(function() return svc:GetState("Time") end)
            if ok2 and type(t2) == "number" then return t2 end
            local ok3, t3 = pcall(function() return svc.Get("Time") end)
            if ok3 and type(t3) == "number" then return t3 end
        end
        return nil
    end

    local function readRoundStatus()
        local svc = getStateSvc()
        if svc then
            local ok, st = pcall(function() return svc:Get("RoundStatus") end)
            if ok and st ~= nil then return st end
            local ok2, st2 = pcall(function() return svc:GetState("RoundStatus") end)
            if ok2 and st2 ~= nil then return st2 end
        end
        return nil
    end

    local function computeRoundSig()
        local sigParts = {}

        local st = readRoundStatus()
        if st ~= nil then
            table.insert(sigParts, "S:" .. tostring(st))
        end

        local pg = lp:FindFirstChild("PlayerGui")
        local gameHud = pg and pg:FindFirstChild("GameHud")
        local round = gameHud and gameHud:FindFirstChild("Round")
        if round then
            for _, name in ipairs({"NormalRound", "PreRound", "Queue", "RoundTimer"}) do
                local node = round:FindFirstChild(name)
                if node and node:IsA("GuiObject") then
                    table.insert(sigParts, name .. ":" .. tostring(node.Visible))
                end
            end
        end

        if #sigParts == 0 then return nil end
        return table.concat(sigParts, "|")
    end

    local function sendTimeSignal(seconds)
        local remote = findTimeRemote()
        if not remote or type(firesignal) ~= "function" then return false end
        local ok = pcall(function()
            firesignal(remote.OnClientEvent, "Time", math.floor(seconds))
        end)
        return ok
    end

    setTimerForce = function(state)
        timerForceOn = state

        if renderConn then pcall(function() renderConn:Disconnect() end) renderConn = nil end
        if timeEventConn then pcall(function() timeEventConn:Disconnect() end) timeEventConn = nil end

        if not state then return end

        local remote = findTimeRemote()
        if remote then
            local ok = pcall(function()
                timeEventConn = remote.OnClientEvent:Connect(function(stateType, value)
                    if stateType == "Time" and type(value) == "number" then
                        serverTimeReceived = true
                        currentSeconds = math.max(0, math.floor(value + 0.5))
                        lastTickClock = os.clock()
                    end
                end)
            end)
            if not ok then timeEventConn = nil end
        end

        lastRoundSig = computeRoundSig()

        local sv = readServerTime()
        if sv then
            serverTimeReceived = true
            currentSeconds = math.max(0, math.floor(sv + 0.5))
        else
            serverTimeReceived = false
            currentSeconds = 0
        end
        lastTickClock = os.clock()
        scanAndForceTimers()

        notify("Timer", "Timer HUD ON. Source: ServerStateRegistryService/Remote Time.", 3)

        renderConn = RunService.RenderStepped:Connect(function()
            if not timerForceOn then return end
            local now = os.clock()
            if now - lastForce < FORCE_INTERVAL then return end
            lastForce = now

            local rs = computeRoundSig()
            if rs ~= lastRoundSig then
                lastRoundSig = rs
                local sv2 = readServerTime()
                if sv2 then
                    serverTimeReceived = true
                    currentSeconds = math.max(0, math.floor(sv2 + 0.5))
                    lastTickClock = now
                end
            end

            scanAndForceTimers()

            if now - lastTickClock >= 1 then
                lastTickClock = now
                local svNow = readServerTime()
                if svNow then
                    serverTimeReceived = true
                    currentSeconds = math.max(0, math.floor(svNow + 0.5))
                end
            end
        end)
    end

    local timerToggle = TimerSection:Toggle({
        Title = "Show Round Timer Always",
        Desc = "Source: ServerStateRegistryService:Get('Time') + Remote Time.",
        Value = CONFIG.timerHudState,
        Callback = function(state)
            CONFIG.timerHudState = state
            setTimerForce(state)
        end
    })
    UI_MAP.timerHudState = timerToggle

    TimerSection:Button({
        Title = "Force Round Timer Once",
        Callback = function()
            local n = scanAndForceTimers()
            local sv = readServerTime()
            if sv then
                serverTimeReceived = true
                currentSeconds = math.max(0, math.floor(sv + 0.5))
                lastTickClock = os.clock()
            else
                sendTimeSignal(currentSeconds)
            end
            notify("Timer", "Forced " .. tostring(n) .. " label(s) | serverTime=" .. tostring(sv ~= nil) .. " | " .. formatTime(currentSeconds), 2)
        end
    })

    TimerSection:Button({
        Title = "Debug Timer (see console F9)",
        Callback = function()
            local svc = getStateSvc()
            local sv = readServerTime()
            local st = readRoundStatus()
            local remote = findTimeRemote()
            local n = scanAndForceTimers()

            print("=== Timer Debug ===")
            print("StateSvc:", svc ~= nil)
            print("RoundStatus:", tostring(st))
            print("Time:", tostring(sv))
            print("Remote:", remote ~= nil)
            print("TimerLabels found:", n)
            print("currentSeconds:", currentSeconds, "serverTimeReceived:", serverTimeReceived)
            print("RoundSig:", tostring(lastRoundSig))

            notify("Debug Timer", "svc=" .. tostring(svc ~= nil) .. " time=" .. tostring(sv) .. " remote=" .. tostring(remote ~= nil) .. " labels=" .. tostring(n), 5)
        end
    })
end

-- ============================================================
-- 3. SERVER CONTROL
-- ============================================================
do
    local ServerSection = MischTab:Section({ Title = "Server Control", Side = "Right", Collapsed = false })
    local infoLabel

    local function doRejoin()
        if CONFIG.confirmRejoin then
            confirmDialog("Rejoin Server", "Are you sure you want to rejoin?", {
                { Title = "Yes", Variant = "Primary", Callback = function()
                    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
                end },
                { Title = "Cancel", Variant = "Tertiary", Callback = function() end },
            })
        else
            pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end)
        end
    end

    local function doServerHop()
        task.spawn(function()
            local ok, result = pcall(function()
                local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
                local body = game:HttpGet(url)
                local data = HttpService:JSONDecode(body)
                local servers = data and data.data or {}
                local candidates = {}
                for _, s in ipairs(servers) do
                    if s.id and s.playing and s.maxPlayers and s.playing < s.maxPlayers and s.id ~= game.JobId then
                        table.insert(candidates, s)
                    end
                end
                if #candidates == 0 then return nil end
                return candidates[1]
            end)
            if ok and result then
                local function go()
                    notify("Server Hop", "Teleporting to another server...", 3)
                    pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, result.id, lp) end)
                end
                if CONFIG.confirmRejoin then
                    confirmDialog("Server Hop", "Teleport to another server?", {
                        { Title = "Yes", Variant = "Primary", Callback = go },
                        { Title = "Cancel", Variant = "Tertiary", Callback = function() end },
                    })
                else
                    go()
                end
            else
                notify("Server Hop", "No free server found.", 3)
            end
        end)
    end

    ServerSection:Paragraph({ Title = "Server Info", Desc = "JobId & PlaceId of current server." })
    infoLabel = ServerSection:Paragraph({
        Title = "Current Server",
        Desc = "JobId: " .. tostring(game.JobId) .. "\nPlaceId: " .. tostring(game.PlaceId),
    })

    ServerSection:Button({ Title = "Rejoin Server", Callback = doRejoin })
    ServerSection:Button({ Title = "Server Hop", Callback = doServerHop })
    ServerSection:Button({
        Title = "Copy JobId",
        Callback = function()
            local ok = pcall(function()
                if setclipboard then setclipboard(game.JobId) elseif toclipboard then toclipboard(game.JobId) end
            end)
            notify("Copied", ok and "JobId copied to clipboard." or "Failed to copy JobId.", 2)
        end,
    })
    ServerSection:Button({
        Title = "Copy PlaceId",
        Callback = function()
            local ok = pcall(function()
                if setclipboard then setclipboard(tostring(game.PlaceId)) elseif toclipboard then toclipboard(tostring(game.PlaceId)) end
            end)
            notify("Copied", ok and "PlaceId copied to clipboard." or "Failed to copy PlaceId.", 2)
        end,
    })
    ServerSection:Button({
        Title = "Refresh Info",
        Callback = function()
            if infoLabel and infoLabel.SetDesc then
                pcall(function()
                    infoLabel:SetDesc("JobId: " .. tostring(game.JobId) .. "\nPlaceId: " .. tostring(game.PlaceId))
                end)
            end
        end,
    })
end

-- ============================================================
-- 4. TELEPORT TO PLAYER
-- ============================================================
do
    local TpSection = MischTab:Section({ Title = "Teleport to Player", Side = "Right", Collapsed = false })
    local selectedName = nil
    local followEnabled = false

    local function refreshPlayerDropdown()
        local names = {}
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp then
                table.insert(names, plr.Name)
            end
        end
        return names
    end

    TpSection:Dropdown({
        Title = "Select Player",
        Values = refreshPlayerDropdown(),
        Value = nil,
        AllowNone = true,
        Callback = function(v)
            selectedName = v
        end,
    })

    TpSection:Button({
        Title = "Refresh Player List",
        Callback = function()
            local names = refreshPlayerDropdown()
            notify("Player List", #names .. " players available.", 2)
        end,
    })

    TpSection:Button({
        Title = "TP to Player",
        Callback = function()
            if not selectedName or selectedName == "" then
                notify("TP Player", "Select a player first.", 2)
                return
            end
            local target = Players:FindFirstChild(selectedName)
            if not target or not target.Character then
                notify("TP Player", "Target not found / no character.", 2)
                return
            end
            local myChar = lp.Character
            local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
            local theirHrp = target.Character:FindFirstChild("HumanoidRootPart")
            if myHrp and theirHrp then
                pcall(function()
                    myHrp.CFrame = theirHrp.CFrame + Vector3.new(0, 3, 0)
                end)
                notify("TP Player", "Teleported to " .. selectedName, 2)
            end
        end,
    })

    TpSection:Toggle({
        Title = "Follow Player",
        Desc = "Lock your HRP to target HRP every frame.",
        Value = false,
        Callback = function(v)
            followEnabled = v
            followTarget = v and selectedName or nil
            if followConn then pcall(function() followConn:Disconnect() end) followConn = nil end
            if v then
                followConn = RunService.Heartbeat:Connect(function()
                    if not followEnabled then return end
                    local target = followTarget and Players:FindFirstChild(followTarget)
                    local theirChar = target and target.Character
                    local theirHrp = theirChar and theirChar:FindFirstChild("HumanoidRootPart")
                    local myChar = lp.Character
                    local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
                    if theirHrp and myHrp then
                        pcall(function()
                            myHrp.CFrame = theirHrp.CFrame + Vector3.new(0, 3, 0)
                        end)
                    end
                end)
            end
        end,
    })
end

-- ============================================================
-- 5. KEYBIND MANAGER
-- ============================================================
do
    local KeySection = MischTab:Section({ Title = "Keybind Manager", Side = "Left", Collapsed = false })

    local function applyKeybind(action, keyName)
        KEYBINDS[action] = keyName
        if keybindConns[action] then
            pcall(function() keybindConns[action]:Disconnect() end)
            keybindConns[action] = nil
        end
        local keyCode = Enum.KeyCode[keyName]
        if not keyCode then return end
        keybindConns[action] = UserInputService.InputBegan:Connect(function(input, gpe)
            if gpe then return end
            if input.KeyCode ~= keyCode then return end
            if action == "antiBot" then
                CONFIG.antiBotEnabled = not CONFIG.antiBotEnabled
                notify("Anti Nextbot", CONFIG.antiBotEnabled and "ON" or "OFF", 2)
            elseif action == "autoFarm" then
                CONFIG.farmEnabled = not CONFIG.farmEnabled
                notify("Auto Farm", CONFIG.farmEnabled and "ON" or "OFF", 2)
            elseif action == "spawnPart" then
                CONFIG.spawnPartEnabled = not CONFIG.spawnPartEnabled
                if CONFIG.spawnPartEnabled then
                    pcall(function() createSpawnPart() end)
                    task.wait(0.2)
                    pcall(function() tpToSpawn() end)
                end
                notify("Spawn Part", CONFIG.spawnPartEnabled and "ON" or "OFF", 2)
            elseif action == "timerHud" then
                if setTimerForce then
                    local newState = not (CONFIG.timerHudState == true)
                    CONFIG.timerHudState = newState
                    setTimerForce(newState)
                    notify("Timer HUD", newState and "ON" or "OFF", 2)
                end
            elseif action == "holdJumpBtn" then
                CONFIG.holdJumpButtonEnabled = not CONFIG.holdJumpButtonEnabled
                notify("Hold Jump Button", CONFIG.holdJumpButtonEnabled and "ON" or "OFF", 2)
            elseif action == "espPlayer" then
                CONFIG.playerEspEnabled = not CONFIG.playerEspEnabled
                pcall(function() updateAllPlayerEsp() end)
                notify("ESP Player", CONFIG.playerEspEnabled and "ON" or "OFF", 2)
            end
        end)
    end

    local function makeKeybindInput(title, action, defaultKey)
        KeySection:Input({
            Title = title,
            Placeholder = "Example: F1 / G / H",
            ClearTextOnFocus = false,
            Callback = function(value)
                local keyName = tostring(value or ""):upper():gsub("%s", "")
                if keyName == "" then return end
                if not Enum.KeyCode[keyName] then
                    notify("Keybind", "Invalid key: " .. keyName, 2)
                    return
                end
                applyKeybind(action, keyName)
                notify("Keybind", title .. " → " .. keyName, 2)
            end,
        })
        applyKeybind(action, defaultKey)
    end

    makeKeybindInput("Anti Nextbot Key", "antiBot", KEYBINDS.antiBot)
    makeKeybindInput("Auto Farm Key", "autoFarm", KEYBINDS.autoFarm)
    makeKeybindInput("Spawn Part Key", "spawnPart", KEYBINDS.spawnPart)
    makeKeybindInput("Timer HUD Key", "timerHud", KEYBINDS.timerHud)
    makeKeybindInput("Hold Jump Button Key", "holdJumpBtn", KEYBINDS.holdJumpBtn)
    makeKeybindInput("ESP Player Key", "espPlayer", KEYBINDS.espPlayer)
end

-- 6. ROUND HUD
do
    local RoundSection = MischTab:Section({ Title = "Round HUD", Side = "Right", Collapsed = false })
    local roundHudState = { enabled = false }
    local rGui, uiRoundP, uiRoundA, uiRoundB, uiRoundC = nil, nil, nil, nil, nil
    local frames, fpsAvg, hudAcc = 0, 1/60, 0
    local dAlive, dDowned, dBots = 0, 0, 0

    local function ensureRoundGui()
        if rGui and rGui.Parent then return end
        if rGui then pcall(function() rGui:Destroy() end) end

        rGui = Instance.new("ScreenGui")
        rGui.Name = "AtomicRoundHUD_Gui"
        rGui.ResetOnSpawn = false
        rGui.DisplayOrder = 999998
        rGui.IgnoreGuiInset = true
        local okp = pcall(function() rGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
        if not okp or not rGui.Parent then rGui.Parent = lp:WaitForChild("PlayerGui") end

        uiRoundP = Instance.new("Frame")
        uiRoundP.Name = "RoundPanel"
        uiRoundP.Position = UDim2.new(0, 12, 0, 12)
        uiRoundP.Size = UDim2.new(0, 220, 0, 78)
        uiRoundP.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
        uiRoundP.BackgroundTransparency = 0.35
        uiRoundP.BorderSizePixel = 0
        uiRoundP.Visible = false
        uiRoundP.Parent = rGui
        Instance.new("UICorner", uiRoundP).CornerRadius = UDim.new(0, 8)
        local stroke = Instance.new("UIStroke", uiRoundP)
        stroke.Color = Color3.fromRGB(255, 255, 255)
        stroke.Thickness = 1.2
        stroke.Transparency = 0.5

        local function mkLbl(y)
            local l = Instance.new("TextLabel")
            l.BackgroundTransparency = 1
            l.Position = UDim2.new(0, 10, 0, y)
            l.Size = UDim2.new(1, -20, 0, 20)
            l.TextColor3 = Color3.fromRGB(255, 255, 255)
            l.TextSize = 14
            l.Font = Enum.Font.GothamBold
            l.TextXAlignment = Enum.TextXAlignment.Left
            l.Parent = uiRoundP
            return l
        end
        uiRoundA = mkLbl(6)
        uiRoundB = mkLbl(28)
        uiRoundC = mkLbl(50)
    end

    local function refreshRoundData()
        local alive, downed, bots = 0, 0, 0
        local pf = WS:FindFirstChild("Players")
        if pf then
            for _, m in ipairs(pf:GetChildren()) do
                if m:GetAttribute("Team") == "Nextbot" then
                    bots = bots + 1
                else
                    local st = m:GetAttribute("State")
                    if st == "Downed" or st == "Dead" then downed = downed + 1 else alive = alive + 1 end
                end
            end
        end
        dAlive, dDowned, dBots = alive, downed, bots
    end

    RunService.RenderStepped:Connect(function(dt)
        frames = frames + 1
        fpsAvg = fpsAvg * 0.9 + dt * 0.1

        if not roundHudState.enabled then
            if rGui then pcall(function() rGui:Destroy() end) rGui = nil end
            return
        end

        ensureRoundGui()
        hudAcc = hudAcc + dt
        if hudAcc >= 0.2 then
            hudAcc = 0
            pcall(refreshRoundData)
        end

        if uiRoundP then
            uiRoundP.Visible = roundHudState.enabled
            if roundHudState.enabled then
                uiRoundA.Text = string.format("ALIVE %d  DOWNED %d", dAlive, dDowned)
                uiRoundB.Text = string.format("NEXTBOTS %d", dBots)
                local ping = 0
                pcall(function()
                    ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue())
                end)
                uiRoundC.Text = string.format("PING %dms  FPS %d", ping, math.floor(1 / math.max(fpsAvg, 0.001)))
            end
        end
    end)

    RoundSection:Toggle({
        Title = "Show Round HUD",
        Desc = "Show Alive, Downed, Nextbots, Ping, FPS on screen.",
        Value = false,
        Callback = function(state)
            roundHudState.enabled = state == true
            ensureRoundGui()
            if uiRoundP then uiRoundP.Visible = roundHudState.enabled end
        end
    })
end

-- ============================================================
-- 7. TAB: CONFIG
-- ============================================================
do
    local ConfigSection = ConfigTab:Section({ Title = "Config Management", Side = "Left", Collapsed = false })

    local function applyConfig(newCfg)
        if not newCfg then return end
        for k, v in pairs(newCfg) do
            if CONFIG[k] ~= nil then
                if k == "animeFaces" or k == "jumpArea" or k == "tpOffset" or k == "spawnPartSize" or k == "spawnPartColor" or k == "spawnHeightOffset" or k == "nextbotEspColor" or k == "nextbotEspDistColor" or k == "safeZoneEspColor" or k == "espAliveColor" or k == "espDownedColor" or k == "tracerColor" or k == "boxColor" then
                    if typeof(v) == "Color3" or typeof(v) == "Vector3" then
                        CONFIG[k] = v
                    end
                else
                    CONFIG[k] = v
                end
                local ui = UI_MAP[k]
                if ui and ui.Set then
                    pcall(function() ui:Set(v) end)
                end
            end
        end
        pcall(function()
            local char = lp.Character
            local h = char and char:FindFirstChildOfClass("Humanoid")
            if h then
                if CONFIG.jumpPowerEnabled then
                    h.UseJumpPower = true
                    h.JumpPower = CONFIG.jumpPowerValue
                end
                h.WalkSpeed = CONFIG.valueSpeed
            end
        end)
        if setTimerForce then
            pcall(function() setTimerForce(CONFIG.timerHudState == true) end)
        end
        if CONFIG.fullbrightEnabled then pcall(function() applyFullbright() end) end
        if CONFIG.nightSkyEnabled then pcall(function() applyNightSky() end) end
        if CONFIG.noFogEnabled then pcall(function() applyNoFog() end) end
        if CONFIG.noParticlesEnabled then pcall(function() hideAllParticles() end) else pcall(function() restoreAllParticles() end) end
        if CONFIG.noTextureEnabled then pcall(function() applyNoTexture() end) else pcall(function() restoreTextures() end) end
        if CONFIG.fpsBoosterEnabled then pcall(function() applyFpsBooster() end) else pcall(function() restoreFpsBooster() end) end
        if CONFIG.backgroundImageEnabled then
            local img = (CONFIG.backgroundImageUrl and CONFIG.backgroundImageUrl ~= "") and CONFIG.backgroundImageUrl or BG_MAIN_IMAGE
            pcall(function()
                if Window and Window.SetBackgroundImage then
                    Window:SetBackgroundImage(img)
                end
            end)
        else
            pcall(function()
                if Window and Window.SetBackgroundImage then
                    Window:SetBackgroundImage(nil)
                end
            end)
        end
    end

    local PROFILES = {
        Default = {},
        Farm = {
            farmEnabled = true,
            antiBotEnabled = true,
            spawnPartEnabled = true,
            playerEspEnabled = true,
            nextbotEspEnabled = true,
            timerHudState = true,
            fullbrightEnabled = true,
            noFogEnabled = true,
        },
        ["Anti Nextbot"] = {
            antiBotEnabled = true,
            nextbotEspEnabled = true,
            nextbotWarnNotifyEnabled = true,
            safeZoneEspEnabled = true,
            spawnPartEnabled = true,
            timerHudState = true,
        },
        Visual = {
            playerEspEnabled = true,
            nextbotEspEnabled = true,
            tracerEspEnabled = true,
            boxEspEnabled = true,
            distanceEspEnabled = true,
            safeZoneEspEnabled = true,
        },
        ["Max Perf"] = {
            fpsBoosterEnabled = true,
            noTextureEnabled = true,
            noParticlesEnabled = true,
            fullbrightEnabled = true,
            noFogEnabled = true,
            playerEspEnabled = false,
            nextbotEspEnabled = false,
        },
    }

    ConfigSection:Button({
        Title = "Save Config",
        Callback = function()
            if not (writefile and HttpService) then
                notify("Config", "Executor tidak mendukung writefile/readfile.", 3)
                return
            end
            if writeConfigFile() then
                notify("Config", "Saved to " .. CONFIG_FILE, 3)
            else
                notify("Config", "Failed to save config.", 3)
            end
        end,
    })

    ConfigSection:Button({
        Title = "Load Config",
        Callback = function()
            if not (readfile and isfile) then
                notify("Config", "Executor tidak mendukung readfile/isfile.", 3)
                return
            end
            if not isfile(CONFIG_FILE) then
                notify("Config", "config.json not found.", 3)
                return
            end
            local data = readConfigFile()
            if data then
                applyConfig(data)
                notify("Config", "Loaded from " .. CONFIG_FILE, 3)
            else
                notify("Config", "Failed to load config.", 3)
            end
        end,
    })

    ConfigSection:Button({
        Title = "Reset Config",
        Callback = function()
            local function doReset()
                for k, v in pairs(DEFAULT_CONFIG) do
                    CONFIG[k] = v
                end
                applyConfig(DEFAULT_CONFIG)
                notify("Config", "Reset to defaults.", 3)
            end
            if CONFIG.confirmDestroy then
                confirmDialog("Reset Config", "Reset all config to default?", {
                    { Title = "Yes", Variant = "Primary", Callback = doReset },
                    { Title = "Cancel", Variant = "Tertiary", Callback = function() end },
                })
            else
                doReset()
            end
        end,
    })

    ConfigSection:Dropdown({
        Title = "Config Profile",
        Values = {"Default", "Farm", "Anti Nextbot", "Visual", "Max Perf"},
        Value = "Default",
        AllowNone = false,
        Callback = function(selected)
            if PROFILES[selected] then
                local merged = {}
                for k, v in pairs(DEFAULT_CONFIG) do merged[k] = v end
                for k, v in pairs(PROFILES[selected]) do merged[k] = v end
                applyConfig(merged)
                notify("Profile", "Applied profile: " .. selected, 3)
            end
        end,
    })

    local autoSave = false
    ConfigSection:Toggle({
        Title = "Auto Save",
        Desc = "Save config every 10 seconds.",
        Value = false,
        Callback = function(v)
            autoSave = v
        end,
    })
    task.spawn(function()
        while true do
            task.wait(10)
            if autoSave then pcall(writeConfigFile) end
        end
    end)

    ConfigSection:Toggle({
        Title = "Auto Load On Execute",
        Desc = "Automatically load config.json when script starts.",
        Value = false,
        Callback = function(v)
            CONFIG.autoLoadOnExecute = v
        end,
    })

    ConfigSection:Button({
        Title = "Export Config (Copy JSON)",
        Callback = function()
            local ok = pcall(function()
                local data = {}
                for k, v in pairs(CONFIG) do
                    if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then
                        data[k] = v
                    end
                end
                local json = HttpService:JSONEncode(data)
                if setclipboard then setclipboard(json) elseif toclipboard then toclipboard(json) end
            end)
            notify("Export", ok and "Config JSON copied to clipboard." or "Failed to export.", 3)
        end,
    })

    local importInput
    importInput = ConfigSection:Input({
        Title = "Import Config (Paste JSON)",
        Placeholder = "Paste JSON here...",
        ClearTextOnFocus = false,
        Callback = function(value)
            importInput = value
        end,
    })

    ConfigSection:Button({
        Title = "Apply Import",
        Callback = function()
            if not importInput or importInput == "" then
                notify("Import", "Paste JSON first.", 2)
                return
            end
            local ok, data = pcall(function() return HttpService:JSONDecode(importInput) end)
            if ok and type(data) == "table" then
                applyConfig(data)
                notify("Import", "Config imported.", 3)
            else
                notify("Import", "Invalid JSON.", 3)
            end
        end,
    })

    task.spawn(function()
        task.wait(1)
        if CONFIG.autoLoadOnExecute then
            if readfile and isfile and isfile(CONFIG_FILE) then
                local data = readConfigFile()
                if data then
                    applyConfig(data)
                    notify("Config", "Auto-loaded from " .. CONFIG_FILE, 3)
                end
            end
        end
    end)
end

-- ============================================================
-- 8. TAB: SETTINGS
-- ============================================================
do
    local SettingsSection = SettingsTab:Section({ Title = "Interface Settings", Side = "Left", Collapsed = false })

    local themeNames = {}
    pcall(function()
        for name, _ in pairs(WindUI:GetThemes()) do
            table.insert(themeNames, name)
        end
        table.sort(themeNames)
    end)
    if #themeNames == 0 then
        themeNames = {"WindUIPurple"}
    end
    SettingsSection:Dropdown({
        Title = "Theme",
        Desc = "Pick a UI theme.",
        Values = themeNames,
        Value = CONFIG.theme or "WindUIPurple",
        AllowNone = false,
        Callback = function(selected)
            CONFIG.theme = selected
            pcall(function() WindUI:SetTheme(selected) end)
        end,
    })

    local transparencySlider = SettingsSection:Slider({
        Title = "Window Transparency",
        Desc = "0 = solid, 1 = transparent.",
        Value = { Min = 0, Max = 1, Default = CONFIG.windowTransparency or 0.08 },
        Callback = function(v)
            CONFIG.windowTransparency = v
            pcall(function()
                if Window and Window.SetBackgroundTransparency then
                    Window:SetBackgroundTransparency(v)
                end
            end)
        end,
    })
    UI_MAP.windowTransparency = transparencySlider

    local scaleSlider = SettingsSection:Slider({
        Title = "UI Scale",
        Desc = "Scale the window (0.7 - 1.3).",
        Value = { Min = 0.7, Max = 1.3, Default = 1.0 },
        Callback = function(v)
            CONFIG.uiScale = v
            pcall(function()
                if Window and Window.SetScale then
                    Window:SetScale(v)
                end
            end)
        end,
    })
    UI_MAP.uiScale = scaleSlider

    local bgToggle = SettingsSection:Toggle({
        Title = "Background Image",
        Desc = "Show Roblox Asset background image on Window.",
        Value = CONFIG.backgroundImageEnabled ~= false,
        Callback = function(v)
            CONFIG.backgroundImageEnabled = v
            pcall(function()
                if Window and Window.SetBackgroundImage then
                    if v then
                        local img = (CONFIG.backgroundImageUrl and CONFIG.backgroundImageUrl ~= "") and CONFIG.backgroundImageUrl or BG_MAIN_IMAGE
                        Window:SetBackgroundImage(img)
                    else
                        Window:SetBackgroundImage(nil)
                    end
                end
            end)
        end,
    })
    UI_MAP.backgroundImageEnabled = bgToggle

    SettingsSection:Input({
        Title = "Background Image URL",
        Desc = "Tempel rbxassetid://<ImageID> atau https://...",
        Placeholder = "rbxassetid://138265890269057",
        ClearTextOnFocus = false,
        Callback = function(value)
            local v = tostring(value or ""):match("^%s*(.-)%s*$")
            if v == "" then return end
            BG_MAIN_IMAGE = v
            CONFIG.backgroundImageUrl = v
            pcall(function()
                if Window and Window.SetBackgroundImage then
                    Window:SetBackgroundImage(v)
                end
            end)
            notify("Background", "Background image diganti.", 2)
        end,
    })

    SettingsSection:Button({
        Title = "Apply Background URL",
        Callback = function()
            if CONFIG.backgroundImageUrl and CONFIG.backgroundImageUrl ~= "" then
                BG_MAIN_IMAGE = CONFIG.backgroundImageUrl
                pcall(function()
                    if Window and Window.SetBackgroundImage then
                        Window:SetBackgroundImage(CONFIG.backgroundImageUrl)
                    end
                end)
                notify("Background", "URL diterapkan.", 2)
            else
                notify("Background", "Tempel URL dulu di input.", 2)
            end
        end,
    })

    SettingsSection:Button({
        Title = "Reset Window Position",
        Callback = function()
            pcall(function()
                if Window and Window.SetPosition then
                    Window:SetPosition(UDim2.fromOffset(100, 100))
                end
            end)
            notify("Window", "Position reset.", 2)
        end,
    })

    SettingsSection:Button({
        Title = "Reload Script",
        Callback = function()
            if CONFIG.confirmDestroy then
                confirmDialog("Reload Script", "Reload the script?", {
                    { Title = "Yes", Variant = "Primary", Callback = function()
                        pcall(function()
                            if readfile and isfile and isfile("AtomicHub/script.lua") then
                                local src = readfile("AtomicHub/script.lua")
                                local fn = loadstring(src)
                                if fn then fn() else notify("Reload", "Failed to compile.", 3) end
                            else
                                notify("Reload", "script.lua not found. Please re-paste manually.", 4)
                            end
                        end)
                    end },
                    { Title = "Cancel", Variant = "Tertiary", Callback = function() end },
                })
            else
                pcall(function()
                    if readfile and isfile and isfile("AtomicHub/script.lua") then
                        local src = readfile("AtomicHub/script.lua")
                        local fn = loadstring(src)
                        if fn then fn() end
                    else
                        notify("Reload", "script.lua not found.", 4)
                    end
                end)
            end
        end,
    })

    local confirmRejoin = SettingsSection:Toggle({
        Title = "Confirm Before Rejoin",
        Desc = "Ask before Rejoin / Server Hop.",
        Value = CONFIG.confirmRejoin ~= false,
        Callback = function(v)
            CONFIG.confirmRejoin = v
        end,
    })
    UI_MAP.confirmRejoin = confirmRejoin

    local confirmDestroy = SettingsSection:Toggle({
        Title = "Confirm Before Destroy",
        Desc = "Ask before Reset Config / Stop All.",
        Value = CONFIG.confirmDestroy ~= false,
        Callback = function(v)
            CONFIG.confirmDestroy = v
        end,
    })
    UI_MAP.confirmDestroy = confirmDestroy

    local autoRejoin = SettingsSection:Toggle({
        Title = "Auto Rejoin On Kick",
        Desc = "Auto rejoin if character dies / kicked.",
        Value = CONFIG.autoRejoinOnKick == true,
        Callback = function(v)
            CONFIG.autoRejoinOnKick = v
        end,
    })
    UI_MAP.autoRejoinOnKick = autoRejoin

    task.spawn(function()
        while true do
            task.wait(5)
            if CONFIG.autoRejoinOnKick and lp.Parent == Players then
                if not lp.Character or not lp.Character.Parent then
                    pcall(function()
                        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp)
                    end)
                    break
                end
            end
        end
    end)
end

-- ================= WATCHDOG =================
safeLoop(function()
	if CONFIG.spawnPartEnabled then
		if not spawnPart or not spawnPart.Parent then pcall(createSpawnPart) end
	end
	if not lp.Character then
		pcall(applyNightSky)
		pcall(applyFullbright)
		pcall(applyNoFog)
	end
end, 5)

print("[Atomic Hub + Evade v18.0] Loaded! Background rbxassetid://138265890269057, Theme WindUIPurple + Title gradient, Config tab, Settings tab, WindUI Hybrid, Anti Nextbot v2, Nextbot ESP v2, SafeZones ESP, Server Control, TP to Player, Keybind Manager, Low Quality (Heartbeat lock), Timer HUD v11. Spawn Part Decal: rbxassetid://78716225550425 (fallback 100895747289951).")
