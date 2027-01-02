-- ============================================================
-- ATOMIC HUB + EVADE ALL-IN-ONE v20.1
-- + Custom Body Parts (Headless, Korblox)
-- + Auto Revive TP to Downed (Anti-Gagal Total: Multi-Remote, Multi-Tag, HUD Fallback, Resend)
-- + Game Timer HUD (ROUND_TIMER_EXACT + Force Container)
-- + Spawn Part Y Offset 5000, Customizable di Settings
-- + Low Quality v2, Misc v2, UI Scale adaptif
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

-- ================= WINDUI V2 LOADER (Ultimate Anti-Error) =================
local WindUI = nil
do
	print("[Atomic Hub] Loading WindUI...")

	local urls = {
		"https://github.com/Footagesus/WindUI/releases/latest/download/main.lua",
		"https://raw.githubusercontent.com/Footagesus/WindUI/main/dist/main.lua",
		"https://raw.githubusercontent.com/edwin3166/wind-ui-mod/main/WindUI-Hybrid.lua",
	}

	local function safeGetEnv()
		local ok, g = pcall(function() return getgenv() end)
		if ok and type(g) == "table" then return g end
		return nil
	end

	local function tryLoad(url)
		local ok, src = pcall(function() return game:HttpGet(url) end)
		if not ok or type(src) ~= "string" or #src < 1000 then
			warn("[WindUI] fetch fail:", url); return nil
		end
		if type(loadstring) ~= "function" then warn("[WindUI] loadstring nil"); return nil end
		local fn, cerr = loadstring(src)
		if not fn then warn("[WindUI] compile err:", cerr); return nil end

		local env = safeGetEnv()
		if env then
			pcall(function() env.WindUI = nil; env.WindUILib = nil end)
		end
		pcall(function() _G.WindUI = nil end)

		local okRun, ret = pcall(fn)
		if not okRun then warn("[WindUI] runtime err:", ret); return nil end

		-- 1) Return value
		if type(ret) == "table" and (ret.CreateWindow or ret.Window) then
			return ret
		end
		-- 2) getgenv().WindUI
		if env and type(env.WindUI) == "table" and (env.WindUI.CreateWindow or env.WindUI.Window) then
			return env.WindUI
		end
		if env and type(env.WindUILib) == "table" then return env.WindUILib end
		-- 3) _G.WindUI
		if type(_G.WindUI) == "table" and (_G.WindUI.CreateWindow or _G.WindUI.Window) then
			return _G.WindUI
		end
		-- 4) Global `WindUI` langsung di environment function
		local okEnv, fenv = pcall(function() return getfenv(fn) end)
		if okEnv and type(fenv) == "table" then
			local cand = fenv.WindUI
			if type(cand) == "table" and (cand.CreateWindow or cand.Window) then return cand end
		end
		-- 5) shared
		if shared and type(shared.WindUI) == "table" and (shared.WindUI.CreateWindow or shared.WindUI.Window) then
			return shared.WindUI
		end
		warn("[WindUI] lib not found. ret:", type(ret))
		return nil
	end

	for _, url in ipairs(urls) do
		WindUI = tryLoad(url)
		if WindUI then print("[Atomic Hub] WindUI OK:", url); break end
	end

	if not WindUI then
		warn("[Atomic Hub] Failed to load WindUI.")
		return
	end
end

-- ================= THEME =================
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
if not lp then repeat task.wait(0.1) until Players.LocalPlayer; lp = Players.LocalPlayer end
local WS = Workspace

-- ================= BACKGROUND & UI SCALE =================
local BG_MAIN_IMAGE = "rbxassetid://138265890269057"
local BG_OPEN_IMAGE = "rbxassetid://113214063405304"

local cam0 = workspace.CurrentCamera
local vp0 = cam0 and cam0.ViewportSize or Vector2.new(1280, 720)
local UI_SCALE_FACTOR = (vp0.X < 800) and 1.0 or 1.15
local WIN_W = math.clamp(math.floor(vp0.X * 0.85), 700, 920)
local WIN_H = math.clamp(math.floor(vp0.Y * 0.75), 480, 600)

-- ================= CONFIG =================
local DEFAULT_CONFIG = {
	farmEnabled = false, farmInterval = 0.3, tpOffset = Vector3.new(0, 1, 0), pickupWait = 0.7,
	spawnPartEnabled = false, spawnWait = 0.5, spawnPartName = "AutoFarmSpawn",
	spawnPartSize = Vector3.new(65, 2, 65), spawnPartColor = Color3.fromRGB(0, 0, 0),
	spawnPartTransparency = 0, spawnHeightOffset = Vector3.new(0, 5, 0),
	spawnYOffset = 5000, fallThreshold = 150, spawnSafeRadius = 300,
	animeImageId = "rbxassetid://78716225550425",
	animeImageFallback = "rbxassetid://100895747289951",
	animeFaces = { Enum.NormalId.Top, Enum.NormalId.Bottom },
	spawnRotateEnabled = false, spawnRotateSpeed = 30,

	antiBotEnabled = false, nextbotDetectRadius = 30, nextbotWaitAfterEscape = 0.5,
	nextbotWarnRadius = 40, nextbotEspEnabled = true,
	nextbotEspColor = Color3.fromRGB(255, 60, 60),
	nextbotEspDistColor = Color3.fromRGB(255, 255, 255), nextbotWarnNotifyEnabled = true,

	safeZoneEspEnabled = false, safeZoneEspColor = Color3.fromRGB(0, 255, 120),

	selfReviveEnabled = false, autoReviveEnabled = false,
	reviveCheckInterval = 0.25, reviveCooldown = 1.0, clickCooldown = 2.3, reviveTimeValue = 2.2,

	autoReviveTpEnabled = false, autoReviveTpRadius = 6000,
	autoReviveReturn = false, autoReviveSkipDanger = true, autoReviveDangerRadius = 45,

	antiAfkEnabled = false, antiAfkInterval = 60,
	antiAfkTapPos = Vector2.new(0.5, 0.02), antiAfkJumpEnabled = true,

	playerEspEnabled = true, espAliveColor = Color3.fromRGB(0, 255, 0),
	espDownedColor = Color3.fromRGB(255, 255, 0),
	tracerEspEnabled = false, tracerColor = Color3.fromRGB(255, 255, 255), tracerThickness = 1,
	boxEspEnabled = false, boxColor = Color3.fromRGB(0, 255, 0), boxTransparency = 0.5, boxThickness = 1,
	distanceEspEnabled = false,

	fullbrightEnabled = true, nightSkyEnabled = true, noFogEnabled = true, noParticlesEnabled = false,

	fpsBoosterEnabled = false, noTextureEnabled = false,
	disableShadowsEnabled = false, disablePostFxEnabled = false, disableAtmosphereEnabled = false,
	disableDecalsEnabled = false, disableLightsEnabled = false,
	fpsCapEnabled = false, fpsCapValue = 60,
	disableAccessoriesEnabled = false, disableAnimationsEnabled = false,
	autoLowQualityOnNextbot = false, autoLowQualityRadius = 50,

	infSlideEnabled = true, infSlideBoost = 6.5,
	holdJumpEnabled = true, holdJumpButtonEnabled = true,
	minJumpInterval = 0.08, landedDelay = 0.005,
	jumpArea = { xMin = 0.88, xMax = 0.98, yMin = 0.63, yMax = 0.80 },
	jumpPowerEnabled = false, jumpPowerValue = 50, valueSpeed = 16,
	cFrameSpeedBoostEnabled = false, firstPersonCamFixEnabled = true,

	timerHudState = false,

	theme = "WindUIPurple", windowTransparency = 0.08, uiScale = UI_SCALE_FACTOR,
	backgroundImageEnabled = true, backgroundImageUrl = "",
	confirmRejoin = true, confirmDestroy = true,
	autoRejoinOnKick = false, autoLoadOnExecute = false,

	headlessEnabled = false, korbloxEnabled = false,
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
local originalDecals = setmetatable({}, { __mode = "k" })
local originalShadows = setmetatable({}, { __mode = "k" })
local originalLights = setmetatable({}, { __mode = "k" })
local originalAccessories = setmetatable({}, { __mode = "k" })
local originalPostFx = setmetatable({}, { __mode = "k" })
local originalAtmosphere = setmetatable({}, { __mode = "k" })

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
	AutoLowQualityActive = false,
}

local nextbotWarnCooldown = {}
local NEXTBOT_WARN_COOLDOWN = 3
local originalMaterials = setmetatable({}, { __mode = "k" })
local originalQualityLevel = nil
local stats = { startTime = os.clock(), escapes = 0, teleports = 0 }
local waypoints = {}

-- Body parts
local headlessLoopConn = nil
local headlessCharConn = nil
local korbloxLoop = nil
local headCache = {}
local headResolvedAt = -1
local savedHeadLTM = {}
local savedFaceTrans = {}

-- Auto Revive state
local autoReviveBusy = false
local autoReviveCooldownUntil = 0

local KEYBINDS = { antiBot = "F1", autoFarm = "F2", spawnPart = "F3", timerHud = "F4", holdJumpBtn = "F5", espPlayer = "F6" }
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
			if type(v) == "Vector3" then data[k] = { __vector = true, x = v.X, y = v.Y, z = v.Z }
			elseif type(v) == "Color3" then data[k] = { __color3 = true, r = v.R, g = v.G, b = v.B }
			elseif type(v) == "EnumItem" then data[k] = tostring(v)
			elseif type(v) == "table" then
			else data[k] = v end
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
				if v.__vector then out[k] = Vector3.new(v.x or 0, v.y or 0, v.z or 0)
				elseif v.__color3 then out[k] = Color3.new(v.r or 0, v.g or 0, v.b or 0) end
			else out[k] = v end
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
		pcall(function() WindUI:Notify({ Title = title, Content = content, Duration = dur or 3 }) end)
	end
end

local function confirmDialog(title, content, buttons)
	if Window and Window.Dialog then
		Window:Dialog({
			Title = title or "Confirm", Content = content or "Are you sure?",
			Buttons = buttons or {
				{ Title = "Yes", Variant = "Primary", Callback = function() end },
				{ Title = "Cancel", Variant = "Tertiary", Callback = function() end },
			},
		})
	end
end

local function copyToClipboard(text)
	return pcall(function()
		if setclipboard then setclipboard(text) elseif toclipboard then toclipboard(text) end
	end)
end

pcall(function()
	local shared = ReplicatedStorage:FindFirstChild("Shared", true)
	if shared and shared:FindFirstChild("UserData", true) and shared.UserData:FindFirstChild("Remotes", true) then
		ReportJumps = shared.UserData.Remotes:FindFirstChild("ReportJumps", true)
	end
end)

-- ================= WINDOW =================
Window = WindUI:CreateWindow({
	Title = "Atomic Hub", Icon = "crown", Author = "Atomic Hub", Folder = "AtomicHub",
	Size = UDim2.fromOffset(WIN_W, WIN_H), Theme = "WindUIPurple", TwoColumns = true,
	Background = BG_MAIN_IMAGE, BackgroundImageTransparency = 0.25, Transparent = true,
	User = { Enabled = true, Subtitle = "Atomic Hub", Profile = { Enabled = true, Custom = true, Title = "Local Player" } },
})
pcall(function() if Window and Window.SetScale then Window:SetScale(UI_SCALE_FACTOR) end end)
pcall(function()
	if BG_OPEN_IMAGE ~= "" and Window.EditOpenButton then
		Window:EditOpenButton({
			Title = "EVADE", Icon = "zap", IconColor = Color3.fromRGB(255, 255, 255),
			CornerRadius = UDim.new(1, 0), StrokeThickness = 2, StrokeColor = Color3.fromRGB(140, 190, 255),
			Color = ColorSequence.new(Color3.fromRGB(10, 10, 15)), Enabled = true, Draggable = true,
			OnlyMobile = false, Size = UDim2.new(0, 64, 0, 64), Image = BG_OPEN_IMAGE, ImageTransparency = 0.1,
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
local applyLowQualityExtras
local applyHeadless, applyKorblox

-- ================= TAB: MAIN =================
do
	local FarmSec = MainTab:Section({ Title = "Auto Farm", Side = "Left", Collapsed = false })
	local t = FarmSec:Toggle({ Title = "Auto Farm Tickets", Desc = "TP to ticket & pickup automatically", Value = CONFIG.farmEnabled, Callback = function(s) CONFIG.farmEnabled = s end })
	UI_MAP.farmEnabled = t
	t = FarmSec:Slider({ Title = "Pickup Wait (seconds)", Desc = "Delay after TP to ticket", Value = { Min = 0.2, Max = 2.0, Default = 0.7 }, Callback = function(v) CONFIG.pickupWait = v end })
	UI_MAP.pickupWait = t

	local AntiSec = MainTab:Section({ Title = "Anti Nextbot", Side = "Left", Collapsed = false })
	t = AntiSec:Toggle({ Title = "Anti Nextbot", Desc = "Escape when nextbot enters radius 30", Value = CONFIG.antiBotEnabled, Callback = function(s) CONFIG.antiBotEnabled = s end })
	UI_MAP.antiBotEnabled = t
	t = AntiSec:Slider({ Title = "Nextbot Detect Radius", Desc = "1 - 50", Value = { Min = 1, Max = 50, Default = 30 }, Callback = function(v) CONFIG.nextbotDetectRadius = v end })
	UI_MAP.nextbotDetectRadius = t

	local ReviveSec = MainTab:Section({ Title = "Revive", Side = "Right", Collapsed = false })
	t = ReviveSec:Toggle({ Title = "Self Revive", Desc = "Auto SetPlayerMode when dead", Value = CONFIG.selfReviveEnabled, Callback = function(s) CONFIG.selfReviveEnabled = s end })
	UI_MAP.selfReviveEnabled = t
	t = ReviveSec:Toggle({ Title = "Auto Revive (HealIcon)", Desc = "Click HealIcon automatically when downed", Value = CONFIG.autoReviveEnabled, Callback = function(s) CONFIG.autoReviveEnabled = s end })
	UI_MAP.autoReviveEnabled = t

	local AutoRevSec = MainTab:Section({ Title = "Auto TP when Player Downed", Side = "Right", Collapsed = false })
	t = AutoRevSec:Toggle({ Title = "Auto Revive TP to Downed", Desc = "TP to downed player and revive via Remote.", Value = CONFIG.autoReviveTpEnabled, Callback = function(s) CONFIG.autoReviveTpEnabled = s end })
	UI_MAP.autoReviveTpEnabled = t
	t = AutoRevSec:Slider({ Title = "Revive TP Radius", Desc = "Max distance to TP (default 6000)", Value = { Min = 100, Max = 10000, Default = 6000 }, Callback = function(v) CONFIG.autoReviveTpRadius = v end })
	UI_MAP.autoReviveTpRadius = t
	t = AutoRevSec:Toggle({ Title = "Return to Original Position", Desc = "Return after revive (e.g. back to Spawn Part).", Value = CONFIG.autoReviveReturn, Callback = function(s) CONFIG.autoReviveReturn = s end })
	UI_MAP.autoReviveReturn = t
	t = AutoRevSec:Toggle({ Title = "Skip if Nextbot Near", Desc = "Skip revive if nextbot near target.", Value = CONFIG.autoReviveSkipDanger, Callback = function(s) CONFIG.autoReviveSkipDanger = s end })
	UI_MAP.autoReviveSkipDanger = t
	t = AutoRevSec:Slider({ Title = "Danger Radius", Desc = "Nextbot danger distance", Value = { Min = 10, Max = 100, Default = 45 }, Callback = function(v) CONFIG.autoReviveDangerRadius = v end })
	UI_MAP.autoReviveDangerRadius = t

	local SpawnSec = MainTab:Section({ Title = "Spawn Part", Side = "Right", Collapsed = false })
	t = SpawnSec:Toggle({
		Title = "Spawn Part / TP Spawn", Desc = "ON = escape nextbot to Spawn | OFF = escape to SafeZones",
		Value = CONFIG.spawnPartEnabled,
		Callback = function(state)
			CONFIG.spawnPartEnabled = state
			if state then
				pcall(createSpawnPart); task.wait(0.2); pcall(tpToSpawn)
				notify("Spawn Part ON", "Anti Nextbot will escape to Spawn Part.")
			else notify("Spawn Part OFF", "Anti Nextbot will escape to farthest SafeZone.") end
		end,
	})
	UI_MAP.spawnPartEnabled = t

	local AntiAfkSec = MainTab:Section({ Title = "Anti AFK", Side = "Left", Collapsed = false })
	t = AntiAfkSec:Toggle({ Title = "Anti AFK", Desc = "Ghost tap + jump to prevent AFK kick", Value = CONFIG.antiAfkEnabled, Callback = function(s) CONFIG.antiAfkEnabled = s end })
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
	t = NextbotSec:Toggle({ Title = "Nextbot ESP ⚠️", Desc = "Show Nextbot! ⚠️ + \"Name\" [123m].", Value = CONFIG.nextbotEspEnabled, Callback = function(s) CONFIG.nextbotEspEnabled = s end })
	UI_MAP.nextbotEspEnabled = t
	NextbotSec:Colorpicker({ Title = "Nextbot ESP Name Color", Value = CONFIG.nextbotEspColor, Callback = function(c) CONFIG.nextbotEspColor = c end })
	NextbotSec:Colorpicker({ Title = "Nextbot ESP Distance Color", Value = CONFIG.nextbotEspDistColor, Callback = function(c) CONFIG.nextbotEspDistColor = c end })
	t = NextbotSec:Toggle({ Title = "Nextbot Warning Notify", Desc = "Notify warning when nextbot enters radius 40 & approaching you.", Value = CONFIG.nextbotWarnNotifyEnabled, Callback = function(s) CONFIG.nextbotWarnNotifyEnabled = s end })
	UI_MAP.nextbotWarnNotifyEnabled = t

	local SafeSec = VisualTab:Section({ Title = "SafeZones ESP", Side = "Right", Collapsed = false })
	t = SafeSec:Toggle({ Title = "SafeZones ESP", Desc = "Show SafeZone marker (label) on every SafeZone.", Value = CONFIG.safeZoneEspEnabled, Callback = function(s) CONFIG.safeZoneEspEnabled = s end })
	UI_MAP.safeZoneEspEnabled = t
	SafeSec:Colorpicker({ Title = "SafeZones ESP Color", Value = CONFIG.safeZoneEspColor, Callback = function(c) CONFIG.safeZoneEspColor = c end })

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
	t = PerfSec:Toggle({ Title = "FPS Booster", Desc = "Lower rendering quality, disable shadows, cap FPS.", Value = CONFIG.fpsBoosterEnabled, Callback = function(s)
		CONFIG.fpsBoosterEnabled = s
		if s then pcall(applyFpsBooster) else pcall(restoreFpsBooster) end
	end })
	UI_MAP.fpsBoosterEnabled = t
	t = PerfSec:Toggle({ Title = "No Texture", Desc = "Replace all Map BasePart material to SmoothPlastic.", Value = CONFIG.noTextureEnabled, Callback = function(s)
		CONFIG.noTextureEnabled = s
		if s then pcall(applyNoTexture) else pcall(restoreTextures) end
	end })
	UI_MAP.noTextureEnabled = t
	t = PerfSec:Toggle({ Title = "FPS Cap", Desc = "Limit FPS to chosen value.", Value = CONFIG.fpsCapEnabled, Callback = function(s)
		CONFIG.fpsCapEnabled = s
		pcall(function() if setfpscap then setfpscap(s and CONFIG.fpsCapValue or 0) end end)
	end })
	UI_MAP.fpsCapEnabled = t
	PerfSec:Slider({ Title = "FPS Cap Value", Desc = "30 - 240", Value = { Min = 30, Max = 240, Default = 60 }, Callback = function(v)
		CONFIG.fpsCapValue = v
		if CONFIG.fpsCapEnabled then pcall(function() if setfpscap then setfpscap(v) end end) end
	end })

	local RenderSec = LowQualityTab:Section({ Title = "Render Reduction", Side = "Left", Collapsed = false })
	t = RenderSec:Toggle({ Title = "Disable Shadows", Desc = "Disable part shadows + GlobalShadows.", Value = CONFIG.disableShadowsEnabled, Callback = function(s) CONFIG.disableShadowsEnabled = s; pcall(applyLowQualityExtras) end })
	UI_MAP.disableShadowsEnabled = t
	t = RenderSec:Toggle({ Title = "Disable Post Processing", Desc = "Disable Blur/Bloom/SunRays/DOF/ColorCorrection.", Value = CONFIG.disablePostFxEnabled, Callback = function(s) CONFIG.disablePostFxEnabled = s; pcall(applyLowQualityExtras) end })
	UI_MAP.disablePostFxEnabled = t
	t = RenderSec:Toggle({ Title = "Disable Atmosphere & Clouds", Desc = "Remove Atmosphere/Clouds for performance.", Value = CONFIG.disableAtmosphereEnabled, Callback = function(s) CONFIG.disableAtmosphereEnabled = s; pcall(applyLowQualityExtras) end })
	UI_MAP.disableAtmosphereEnabled = t

	local MapSec = LowQualityTab:Section({ Title = "Map Reduction", Side = "Right", Collapsed = false })
	t = MapSec:Toggle({ Title = "Disable Decals & Textures", Desc = "Disable Decal & Texture instances in Map.", Value = CONFIG.disableDecalsEnabled, Callback = function(s) CONFIG.disableDecalsEnabled = s; pcall(applyLowQualityExtras) end })
	UI_MAP.disableDecalsEnabled = t
	t = MapSec:Toggle({ Title = "Disable Lights (Map)", Desc = "Disable PointLight/SpotLight/SurfaceLight.", Value = CONFIG.disableLightsEnabled, Callback = function(s) CONFIG.disableLightsEnabled = s; pcall(applyLowQualityExtras) end })
	UI_MAP.disableLightsEnabled = t

	local CharSec = LowQualityTab:Section({ Title = "Characters", Side = "Left", Collapsed = false })
	t = CharSec:Toggle({ Title = "No Particles", Value = CONFIG.noParticlesEnabled, Callback = function(s) CONFIG.noParticlesEnabled = s; if s then pcall(hideAllParticles) else pcall(restoreAllParticles) end end })
	UI_MAP.noParticlesEnabled = t
	t = CharSec:Toggle({ Title = "Disable Other Accessories", Desc = "Hide accessories of other players.", Value = CONFIG.disableAccessoriesEnabled, Callback = function(s) CONFIG.disableAccessoriesEnabled = s; pcall(applyLowQualityExtras) end })
	UI_MAP.disableAccessoriesEnabled = t
	t = CharSec:Toggle({ Title = "Disable Other Animations", Desc = "Disable Animator of other players.", Value = CONFIG.disableAnimationsEnabled, Callback = function(s) CONFIG.disableAnimationsEnabled = s; pcall(applyLowQualityExtras) end })
	UI_MAP.disableAnimationsEnabled = t

	local EmergSec = LowQualityTab:Section({ Title = "Emergency", Side = "Right", Collapsed = false })
	t = EmergSec:Toggle({ Title = "Auto Low Quality saat Nextbot Dekat", Desc = "Auto aktifin Low Quality preset saat Nextbot dekat.", Value = CONFIG.autoLowQualityOnNextbot, Callback = function(s)
		CONFIG.autoLowQualityOnNextbot = s
		if not s and State.AutoLowQualityActive then State.AutoLowQualityActive = false; pcall(applyLowQualityExtras) end
	end })
	UI_MAP.autoLowQualityOnNextbot = t
	EmergSec:Slider({ Title = "Auto Low Quality Radius", Desc = "10 - 100", Value = { Min = 10, Max = 100, Default = 50 }, Callback = function(v) CONFIG.autoLowQualityRadius = v end })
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
	t = JumpSec:Toggle({ Title = "Hold Jump Button (Hold Jump Area)", Desc = "Hold game Jump button area.", Value = CONFIG.holdJumpButtonEnabled, Callback = function(s) CONFIG.holdJumpButtonEnabled = s; if not s then isHoldingJumpButton = false; State.IsHoldingJump = false end end })
	UI_MAP.holdJumpButtonEnabled = t
	t = JumpSec:Toggle({ Title = "Jump Power Boost", Desc = "Override Humanoid.JumpPower", Value = CONFIG.jumpPowerEnabled, Callback = function(s)
		CONFIG.jumpPowerEnabled = s
		local char = lp.Character; local h = char and char:FindFirstChildOfClass("Humanoid")
		if h then if s then pcall(function() h.UseJumpPower = true; h.JumpPower = CONFIG.jumpPowerValue end) else pcall(function() h.JumpPower = 50 end) end end
	end })
	UI_MAP.jumpPowerEnabled = t
	JumpSec:Slider({ Title = "Jump Power Value", Desc = "0 - 500", Value = { Min = 0, Max = 500, Default = 50 }, Callback = function(v)
		CONFIG.jumpPowerValue = v
		if CONFIG.jumpPowerEnabled then
			local char = lp.Character; local h = char and char:FindFirstChildOfClass("Humanoid")
			if h then pcall(function() h.UseJumpPower = true; h.JumpPower = v end) end
		end
	end })

	local SpeedSec = MovementTab:Section({ Title = "Speed & Camera", Side = "Right", Collapsed = false })
	t = SpeedSec:Slider({ Title = "Movement Speed", Desc = "Humanoid.WalkSpeed 1 - 50", Value = { Min = 1, Max = 50, Default = 16 }, Callback = function(v)
		CONFIG.valueSpeed = v; State.ValueSpeed = v
		local char = lp.Character; local h = char and char:FindFirstChildOfClass("Humanoid")
		if h then pcall(function() h.WalkSpeed = v end) end
	end })
	UI_MAP.valueSpeed = t
	t = SpeedSec:Toggle({ Title = "CFrame Speed Boost", Desc = "Push HRP via CFrame every RenderStepped.", Value = CONFIG.cFrameSpeedBoostEnabled, Callback = function(v)
		CONFIG.cFrameSpeedBoostEnabled = v; State.ActiveCFrameSpeedBoost = v
		if v then
			Connections["CFrameSpeed"] = RunService.RenderStepped:Connect(function()
				local char = lp.Character; local hum2 = char and char:FindFirstChildOfClass("Humanoid"); local hrp = char and char:FindFirstChild("HumanoidRootPart")
				if char and hum2 and hrp and hum2.MoveDirection.Magnitude > 0 then hrp.CFrame = hrp.CFrame + hum2.MoveDirection * math.max(State.ValueSpeed, 1) * 0.08 end
			end)
		elseif Connections["CFrameSpeed"] then pcall(function() Connections["CFrameSpeed"]:Disconnect() end); Connections["CFrameSpeed"] = nil end
	end })
	UI_MAP.cFrameSpeedBoostEnabled = t
	t = SpeedSec:Toggle({ Title = "First Person Camera Fix", Desc = "Hide character parts when camera enters first person.", Value = CONFIG.firstPersonCamFixEnabled, Callback = function(v)
		CONFIG.firstPersonCamFixEnabled = v
		if v then
			Connections["FirstPersonCamFix"] = RunService.RenderStepped:Connect(function()
				local char = lp.Character; local cam = workspace.CurrentCamera
				if char and cam then
					local head = char:FindFirstChild("Head")
					if head then
						local isFirstPerson = (cam.CFrame.Position - head.Position).Magnitude < 2
						for _, part in pairs(char:GetChildren()) do
							if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then part.LocalTransparencyModifier = isFirstPerson and 1 or 0 end
						end
					end
				end
			end)
		elseif Connections["FirstPersonCamFix"] then pcall(function() Connections["FirstPersonCamFix"]:Disconnect() end); Connections["FirstPersonCamFix"] = nil end
	end })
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

-- ================= AUTO REVIVE TP TO DOWNED (v20.1 ANTI-GAGAL TOTAL) =================
local function findInteractRemote()
	-- A. NeoEventsProxy
	local okP, proxyR = pcall(function()
		local proxy = getgenv().NeoEventsProxy
		if proxy then
			local r = proxy.Interact
			if r and r.Parent then return r end
			if proxy.FindFirstChild then
				local r2 = proxy:FindFirstChild("Interact")
				if r2 and r2.Parent then return r2 end
			end
		end
		return nil
	end)
	if okP and proxyR then return proxyR end

	-- B. NeoRemote helper
	local okN, nr = pcall(function()
		if getgenv().NeoRemote then
			local r = getgenv().NeoRemote("Interact")
			if r and r.Parent then return r end
		end
		return nil
	end)
	if okN and nr then return nr end

	-- C. Deep scan nama persis
	local okD, found = pcall(function()
		for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
			if (d:IsA("RemoteEvent") or d:IsA("RemoteFunction")) and d.Name == "Interact" then return d end
		end
		return nil
	end)
	if okD and found then return found end

	-- D. Alt names
	local okAlt, alt = pcall(function()
		local names = { "InteractEvent", "InteractRemote", "CharInteract", "InteractRequest", "Interaction" }
		for _, d in ipairs(ReplicatedStorage:GetDescendants()) do
			if d:IsA("RemoteEvent") then
				for _, n in ipairs(names) do
					if d.Name == n then return d end
				end
			end
		end
		return nil
	end)
	if okAlt and alt then return alt end

	-- E. Objects.Game.Character.Client
	local okPath, pathR = pcall(function()
		local obj = ReplicatedStorage:FindFirstChild("Objects")
		local gameM = obj and obj:FindFirstChild("Game")
		local charM = gameM and gameM:FindFirstChild("Character")
		local clientM = charM and charM:FindFirstChild("Client")
		if clientM then
			for _, d in ipairs(clientM:GetDescendants()) do
				if d:IsA("RemoteEvent") and d.Name == "Interact" then return d end
			end
		end
		return nil
	end)
	if okPath and pathR then return pathR end

	return nil
end

local function getReviveTag(plr, char)
	local candidates = {}
	if char then
		pcall(function() table.insert(candidates, char:GetAttribute("Tag")) end)
		pcall(function() table.insert(candidates, char:GetAttribute("ReviveTag")) end)
		pcall(function() table.insert(candidates, char:GetAttribute("UserId")) end)
		pcall(function() table.insert(candidates, char.Name) end)
	end
	if plr then
		pcall(function() table.insert(candidates, plr:GetAttribute("Tag")) end)
		pcall(function() table.insert(candidates, plr:GetAttribute("ReviveTag")) end)
		pcall(function() table.insert(candidates, plr.UserId)) end)
		pcall(function() table.insert(candidates, plr.Name) end)
		pcall(function() table.insert(candidates, plr.DisplayName) end)
	end
	for _, c in ipairs(candidates) do
		if c ~= nil and c ~= "" then return c end
	end
	return nil
end

local function getReviveLengthSafe()
	local len = 1.5
	pcall(function()
		local char = lp.Character
		if char then
			local dr = char:FindFirstChild("DataRegistry")
			if dr and dr.Get then
				local v = dr:Get("ReviveLength")
				if type(v) == "number" and v > 0 and v < 10 then len = v end
			end
			local v2 = char:GetAttribute("ReviveLength")
			if type(v2) == "number" and v2 > 0 and v2 < 10 then len = v2 end
			local v3 = char:GetAttribute("ReviveTime")
			if type(v3) == "number" and v3 > 0 and v3 < 10 then len = v3 end
		end
		local gameFolder = WS:FindFirstChild("Game")
		local settings = gameFolder and gameFolder:FindFirstChild("Settings")
		if settings then
			local v4 = settings:GetAttribute("ReviveTime")
			if type(v4) == "number" and v4 > 0 and v4 < 10 then len = v4 end
		end
	end)
	return len
end

local function clickReviveHud()
	local clicked = false
	pcall(function()
		local pg = lp:FindFirstChild("PlayerGui")
		if not pg then return end
		local names = { "ReviveIcon", "Revive", "ReviveButton", "HelpIcon", "HealIcon", "ReviveBtn" }
		local function findBtn(container)
			if not container then return nil end
			for _, n in ipairs(names) do
				local b = container:FindFirstChild(n, true)
				if b and (b:IsA("GuiButton") or b:IsA("ImageButton") or b:IsA("TextButton")) and b.Visible ~= false then return b end
			end
			for _, d in ipairs(container:GetDescendants()) do
				if d:IsA("GuiButton") and d.Visible ~= false then
					local dn = string.lower(d.Name)
					if dn:find("revive", 1, true) or dn:find("help", 1, true) then return d end
				end
			end
			return nil
		end
		local btn = findBtn(pg:FindFirstChild("Game")) or findBtn(pg)
		if btn then
			pcall(function() btn.Active = true end)
			if type(firesignal) == "function" then
				pcall(function() firesignal(btn.MouseButton1Down) end)
				pcall(function() firesignal(btn.MouseButton1Click) end)
				pcall(function() firesignal(btn.Activated) end)
				pcall(function() firesignal(btn.MouseButton1Up) end)
				clicked = true
			end
			if getconnections then
				for _, sig in ipairs({"MouseButton1Click", "Activated", "MouseButton1Down", "MouseButton1Up"}) do
					pcall(function()
						local sigObj = btn[sig]
						if sigObj then
							for _, conn in pairs(getconnections(sigObj)) do
								if conn.Function then pcall(conn.Function); clicked = true end
								if conn.Fire then pcall(conn.Fire, conn); clicked = true end
							end
						end
					end)
				end
			end
			clicked = true
		end
	end)
	return clicked
end

local function fireReviveRemote(tag, hold)
	if not tag then return false end
	local interact = findInteractRemote()
	if interact then
		local ok1 = pcall(function()
			if hold then interact:FireServer("Revive", tag, true)
			else interact:FireServer("Revive", tag) end
		end)
		if CONFIG.debugErrors then
			print("[AutoRevive] Fire", hold and "hold" or "release", "→", tostring(tag), "| remote:", interact:GetFullName(), "| ok:", ok1)
		end
		if ok1 then return true end
		pcall(function() interact:FireServer("Revive", tag, false) end)
		pcall(function() interact:FireServer("Revive", tag) end)
		pcall(function() interact:FireServer("Revive", { tag }) end)
		pcall(function() interact:FireServer("Revive") end)
		pcall(function() interact:FireServer("Revive", true) end)
		return true
	end
	local okHud = clickReviveHud()
	if CONFIG.debugErrors then print("[AutoRevive] HUD fallback:", okHud, "| remote:nil") end
	return okHud
end

local function isCharDownedSafe(char)
	if not char or not char.Parent then return false end
	local state = false
	pcall(function()
		local h = char:FindFirstChildOfClass("Humanoid")
		if h and h.Health <= 0 then state = true end
		if char:GetAttribute("Downed") == true then state = true end
		if char:GetAttribute("State") == "Downed" then state = true end
		if char:GetAttribute("IsDowned") == true then state = true end
		local plr = Players:GetPlayerFromCharacter(char)
		if plr then
			if plr:GetAttribute("Downed") == true then state = true end
			if plr:GetAttribute("State") == "Downed" then state = true end
		end
	end)
	return state
end

local function nextbotNear(pos, radius)
	local found = false
	pcall(function()
		local pf = WS:FindFirstChild("Players")
		if not pf then return end
		for _, m in ipairs(pf:GetChildren()) do
			if m:IsA("Model") then
				local isPlayer = false
				for _, p in ipairs(Players:GetPlayers()) do if p.Name == m.Name then isPlayer = true; break end end
				if not isPlayer then
					local root = m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Head")
					if root and (root.Position - pos).Magnitude <= radius then found = true; break end
				end
			end
		end
	end)
	return found
end

local function getDownedList(maxRange)
	local list = {}
	local myChar = lp.Character
	local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myHrp then return list end
	local myPos = myHrp.Position
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= lp then
			local char = plr.Character
			if char and char.Parent and isCharDownedSafe(char) then
				local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("PrimaryPart") or char:FindFirstChild("Head")
				if root then
					local dx = root.Position.X - myPos.X
					local dz = root.Position.Z - myPos.Z
					local horD = math.sqrt(dx*dx + dz*dz)
					if horD <= maxRange then table.insert(list, { player = plr, char = char, root = root, dist = horD }) end
				end
			end
		end
	end
	table.sort(list, function(a, b) return a.dist < b.dist end)
	return list
end

local function doAutoReviveTp()
	if not CONFIG.autoReviveTpEnabled then return end
	if autoReviveBusy then return end
	if os.clock() < autoReviveCooldownUntil then return end
	local myChar = lp.Character
	local myHrp = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myHrp then return end
	local myHum = myChar:FindFirstChildOfClass("Humanoid")
	if myHum and myHum.Health <= 0 then return end
	if isCharDownedSafe(myChar) then return end

	local downed = getDownedList(CONFIG.autoReviveTpRadius or 6000)
	if #downed == 0 then return end

	local target = downed[1]
	if CONFIG.autoReviveSkipDanger and nextbotNear(target.root.Position, CONFIG.autoReviveDangerRadius or 45) then return end

	local tag = getReviveTag(target.player, target.char)
	if not tag then return end

	autoReviveBusy = true
	local originCFrame = myHrp.CFrame
	local moved = false

	task.spawn(function()
		pcall(function()
			local tpCF = target.root.CFrame + Vector3.new(0, 0, 2)
			myHrp.AssemblyLinearVelocity = Vector3.zero
			myHrp.CFrame = tpCF
			moved = true
			task.wait(0.08)

			if CONFIG.debugErrors then
				print("[AutoRevive] Target:", target.player.Name, "| tag:", tostring(tag), "| dist:", math.floor(target.dist))
			end

			local fired = fireReviveRemote(tag, true)
			if not fired then task.wait(0.1); fireReviveRemote(tag, true) end

			local len = getReviveLengthSafe() + 0.15
			local t0 = os.clock()
			while os.clock() - t0 < len do
				if not CONFIG.autoReviveTpEnabled then break end
				local c2 = lp.Character; local r2 = c2 and c2:FindFirstChild("HumanoidRootPart")
				local tp = target.root
				if r2 and tp and tp.Parent then
					if (r2.Position - tp.Position).Magnitude > 8 then pcall(function() r2.CFrame = tp.CFrame + Vector3.new(0, 0, 2) end) end
				end
				task.wait(0.05)
			end

			fireReviveRemote(tag, false)

			local resend = 0
			local deadline = os.clock() + 1.5
			while os.clock() < deadline and resend < 3 do
				task.wait(0.2)
				if isCharDownedSafe(target.char) then
					fireReviveRemote(tag, true)
					task.wait(0.08)
					fireReviveRemote(tag, false)
					resend = resend + 1
				else break end
			end

			if isCharDownedSafe(target.char) then clickReviveHud(); task.wait(0.2) end

			if moved and CONFIG.autoReviveReturn then
				local r3 = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
				if r3 then r3.AssemblyLinearVelocity = Vector3.zero; r3.CFrame = originCFrame end
			end
		end)
		autoReviveBusy = false
		autoReviveCooldownUntil = os.clock() + 0.3
	end)
end

safeLoop(function() pcall(doAutoReviveTp) end, 0.2)

-- ================= SPAWN PART =================
createSpawnPart = function()
	local existing = WS:FindFirstChild(CONFIG.spawnPartName)
	if existing and existing:IsA("BasePart") then
		local topGui = existing:FindFirstChild("AnimeSurface_" .. tostring(Enum.NormalId.Top))
		local topImg = topGui and topGui:FindFirstChild("AnimeImage")
		local valid = topImg ~= nil and topImg.Image ~= "" and topImg.Parent ~= nil
		if valid then
			pcall(function() existing.Size = CONFIG.spawnPartSize; existing.Color = CONFIG.spawnPartColor; existing.Transparency = CONFIG.spawnPartTransparency end)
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
				if image.Image ~= CONFIG.animeImageFallback then image.Image = CONFIG.animeImageFallback end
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
	if not spawnCFrame then pcall(createSpawnPart); if not spawnCFrame then return false end end
	local char = lp.Character; if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return false end
	pcall(function() hrp.CFrame = spawnCFrame + CONFIG.spawnHeightOffset end)
	return true
end

isAtSpawnArea = function()
	if not spawnCFrame then return false end
	local char = lp.Character; if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return false end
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
					local sc = scoreFor(obj.Position)
					if sc > bestScore then bestScore = sc; bestPos = obj.Position end
				end
			end
		end)
		return bestPos
	end
	local safeZonesFolder = map:FindFirstChild("SafeZones")
	if safeZonesFolder then local p = pickFarthest(safeZonesFolder); if p then return p end end
	local bestPos2, bestScore2 = nil, -math.huge
	pcall(function()
		for _, obj in ipairs(map:GetDescendants()) do
			if obj:IsA("BasePart") and obj.CanCollide then
				local nm = obj.Name
				if nm and nm:lower():find("safezone") then
					local sc = scoreFor(obj.Position)
					if sc > bestScore2 then bestScore2 = sc; bestPos2 = obj.Position end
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
	local char = lp.Character; if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return false end
	local myPos = hrp.Position
	local nextbot, dist = findNearestNextbot(myPos)
	if not nextbot or dist > CONFIG.nextbotDetectRadius then return false end

	if CONFIG.spawnPartEnabled then
		if not spawnCFrame then createSpawnPart() end
		if spawnCFrame then
			pcall(function() hrp.CFrame = spawnCFrame + CONFIG.spawnHeightOffset end)
			stats.escapes = stats.escapes + 1
			return true
		end
	end

	local botRoot = nextbot:FindFirstChild("HumanoidRootPart") or nextbot:FindFirstChild("Head")
	local botPos = botRoot and botRoot.Position or myPos
	local safePos = findFarthestSafeZone(botPos, myPos)
	if safePos then
		pcall(function() hrp.CFrame = CFrame.new(safePos + Vector3.new(0, 3, 0)) end)
		stats.escapes = stats.escapes + 1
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
	local char = lp.Character; if not char then return false end
	local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return false end
	pcall(function() hrp.CFrame = CFrame.new(pos + CONFIG.tpOffset) end)
	stats.teleports = stats.teleports + 1
	return true
end

-- ================= ANTI AFK =================
local function ghostTap()
	if not CONFIG.antiAfkEnabled or not VirtualInputManager then return end
	local cam = workspace.CurrentCamera; if not cam then return end
	local vp = cam.ViewportSize; if vp.X <= 0 or vp.Y <= 0 then return end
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
	local char = lp.Character; if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
	local myPos = hrp.Position

	if CONFIG.spawnPartEnabled and spawnY and myPos.Y < spawnY - CONFIG.fallThreshold then pcall(tpToSpawn); return end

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
		if CONFIG.spawnPartEnabled and lastPickupTime > 0 and not isAtSpawnArea() then pcall(tpToSpawn); lastPickupTime = 0 end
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

	if CONFIG.spawnPartEnabled and lastPickupTime > 0 and not isAtSpawnArea() then pcall(tpToSpawn); lastPickupTime = 0 end
end, 0.1)

-- ================= MAP / RESPAWN =================
safeLoop(function()
	local now = os.clock()
	if now - lastMapCheck < 2 then return end
	lastMapCheck = now
	local ok, sig = pcall(function()
		local s = ""
		local map = WS:FindFirstChild("Map"); if map then s = s .. "M:" .. #map:GetChildren() end
		local pf = WS:FindFirstChild("Players"); if pf then s = s .. "|P:" .. #pf:GetChildren() end
		return s .. "|W:" .. #WS:GetChildren()
	end)
	if not ok or not sig then return end
	if sig ~= lastMapSig then
		lastMapSig = sig
		lastFarm, totalTicketsFound = 0, 0
		if CONFIG.spawnPartEnabled then
			spawnCFrame, spawnPart, spawnY = nil, nil, nil
			task.wait(1); pcall(createSpawnPart); task.wait(0.5); pcall(tpToSpawn)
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
		if pos.X >= xMin and pos.X <= xMax and pos.Y >= yMin and pos.Y <= yMax then return true end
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
		if isTouchingJumpArea() then isHoldingJumpButton = true; State.IsHoldingJump = true end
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
	hum = h; jumpCounter = 1; lastJumpTime = 0; justLanded = false
	if State.ValueSpeed then pcall(function() h.WalkSpeed = State.ValueSpeed end) end
	pcall(function()
		h.StateChanged:Connect(function(_, newState)
			if newState == Enum.HumanoidStateType.Landed then justLanded = true; landedAt = os.clock() end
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
	if CONFIG.spawnPartEnabled then spawnCFrame, spawnPart, spawnY = nil, nil, nil; pcall(createSpawnPart); pcall(tpToSpawn) end
	if CONFIG.jumpPowerEnabled then local h = char:FindFirstChildOfClass("Humanoid"); if h then pcall(function() h.UseJumpPower = true; h.JumpPower = CONFIG.jumpPowerValue end) end end
	if CONFIG.headlessEnabled then pcall(applyHeadless, true) end
	if CONFIG.korbloxEnabled then pcall(applyKorblox, true) end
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
					if forceJump() then lastJumpTime = now; bhopLandedFlag = true end
				end
			end
		else bhopLandedFlag = false end
	end
	if CONFIG.holdJumpButtonEnabled and hum and hum.Health > 0 then
		if isHoldingJumpButton and justLanded and (now - landedAt) >= CONFIG.landedDelay then
			if now - lastJumpTime >= CONFIG.minJumpInterval then
				if forceJump() then lastJumpTime = now; justLanded = false end
			end
		end
	end
	if CONFIG.spawnRotateEnabled and spawnPart and spawnPart.Parent then
		spawnPart.CFrame = spawnPart.CFrame * CFrame.Angles(0, math.rad(CONFIG.spawnRotateSpeed) * (1/60), 0)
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

RunService.Heartbeat:Connect(function() pcall(applyFullbright); pcall(applyNoFog); pcall(applyNightSky) end)

-- ================= LOW QUALITY EXTRAS =================
local function applyDisableShadows(state)
	pcall(function()
		if state then
			Lighting.GlobalShadows = false
			for _, obj in ipairs(WS:GetDescendants()) do
				if obj:IsA("BasePart") then
					if originalShadows[obj] == nil then originalShadows[obj] = obj.CastShadow end
					obj.CastShadow = false
				end
			end
		else
			for obj, v in pairs(originalShadows) do if obj and obj.Parent then pcall(function() obj.CastShadow = v end) end end
			table.clear(originalShadows); Lighting.GlobalShadows = true
		end
	end)
end

local function applyDisablePostFx(state)
	local postNames = { BlurEffect = true, BloomEffect = true, SunRaysEffect = true, DepthOfFieldEffect = true, ColorCorrectionEffect = true }
	pcall(function()
		if state then
			for _, obj in ipairs(Lighting:GetChildren()) do
				if postNames[obj.ClassName] then
					if originalPostFx[obj] == nil then originalPostFx[obj] = obj.Enabled end
					obj.Enabled = false
				end
			end
		else
			for obj, v in pairs(originalPostFx) do if obj and obj.Parent then pcall(function() obj.Enabled = v end) end end
			table.clear(originalPostFx)
		end
	end)
end

local function applyDisableAtmosphere(state)
	pcall(function()
		if state then
			for _, obj in ipairs(Lighting:GetChildren()) do
				if obj:IsA("Atmosphere") or obj:IsA("Clouds") then
					if originalAtmosphere[obj] == nil then originalAtmosphere[obj] = obj.Parent end
					obj.Enabled = false
				end
			end
		else
			for obj, _ in pairs(originalAtmosphere) do if obj and obj.Parent then pcall(function() obj.Enabled = true end) end end
			table.clear(originalAtmosphere)
		end
	end)
end

local function applyDisableDecals(state)
	pcall(function()
		if state then
			for _, obj in ipairs(WS:GetDescendants()) do
				if obj:IsA("Decal") or obj:IsA("Texture") then
					if originalDecals[obj] == nil then originalDecals[obj] = obj.Transparency end
					obj.Transparency = 1
				end
			end
		else
			for obj, v in pairs(originalDecals) do if obj and obj.Parent then pcall(function() obj.Transparency = v end) end end
			table.clear(originalDecals)
		end
	end)
end

local function applyDisableLights(state)
	pcall(function()
		if state then
			for _, obj in ipairs(WS:GetDescendants()) do
				if obj:IsA("PointLight") or obj:IsA("SpotLight") or obj:IsA("SurfaceLight") then
					if originalLights[obj] == nil then originalLights[obj] = obj.Enabled end
					obj.Enabled = false
				end
			end
		else
			for obj, v in pairs(originalLights) do if obj and obj.Parent then pcall(function() obj.Enabled = v end) end end
			table.clear(originalLights)
		end
	end)
end

local function applyDisableAccessories(state)
	pcall(function()
		if state then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= lp and plr.Character then
					for _, acc in ipairs(plr.Character:GetChildren()) do
						if acc:IsA("Accessory") then
							if originalAccessories[acc] == nil then originalAccessories[acc] = acc.Parent end
							acc:Destroy()
						end
					end
				end
			end
		end
	end)
end

local function applyDisableAnimations(state)
	pcall(function()
		if state then
			for _, plr in ipairs(Players:GetPlayers()) do
				if plr ~= lp and plr.Character then
					local animator = plr.Character:FindFirstChildOfClass("Animator")
					if animator then
						for _, track in ipairs(animator:GetPlayingAnimationTracks()) do pcall(function() track:Stop() end) end
					end
				end
			end
		end
	end)
end

applyLowQualityExtras = function()
	pcall(function() applyDisableShadows(CONFIG.disableShadowsEnabled or State.AutoLowQualityActive) end)
	pcall(function() applyDisablePostFx(CONFIG.disablePostFxEnabled or State.AutoLowQualityActive) end)
	pcall(function() applyDisableAtmosphere(CONFIG.disableAtmosphereEnabled or State.AutoLowQualityActive) end)
	pcall(function() applyDisableDecals(CONFIG.disableDecalsEnabled or State.AutoLowQualityActive) end)
	pcall(function() applyDisableLights(CONFIG.disableLightsEnabled or State.AutoLowQualityActive) end)
	pcall(function() applyDisableAccessories(CONFIG.disableAccessoriesEnabled or State.AutoLowQualityActive) end)
	pcall(function() applyDisableAnimations(CONFIG.disableAnimationsEnabled or State.AutoLowQualityActive) end)
end

-- ================= NO PARTICLES =================
local PARTICLE_CLASSES = { ParticleEmitter = true, Fire = true, Smoke = true, Sparkles = true, Beam = true, Trail = true, Explosion = true, Atmosphere = true, Clouds = true, BlurEffect = true }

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
		for _, plr in ipairs(Players:GetPlayers()) do if plr.Character then removeParticles(plr.Character) end end
	end)
end

restoreAllParticles = function()
	pcall(function()
		for obj in pairs(originalParticles) do if obj and obj.Parent then pcall(function() obj.Enabled = true end) end end
	end)
end

safeLoop(function() if CONFIG.noParticlesEnabled then pcall(hideAllParticles) end end, 2)

-- ================= FPS BOOSTER =================
applyFpsBooster = function()
	pcall(function()
		if settings and settings().Rendering then
			originalQualityLevel = settings().Rendering.QualityLevel
			settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
		end
	end)
	pcall(function() Lighting.GlobalShadows = false; Lighting.Brightness = 1 end)
	pcall(function() if setfpscap then setfpscap(CONFIG.fpsCapEnabled and CONFIG.fpsCapValue or 60) end end)
end

restoreFpsBooster = function()
	pcall(function()
		if settings and settings().Rendering and originalQualityLevel then settings().Rendering.QualityLevel = originalQualityLevel end
	end)
	pcall(function() Lighting.GlobalShadows = true; Lighting.Brightness = 1.2 end)
	pcall(function() if setfpscap then setfpscap(CONFIG.fpsCapEnabled and CONFIG.fpsCapValue or 0) end end)
end

-- ================= NO TEXTURE =================
applyNoTexture = function()
	pcall(function()
		local map = WS:FindFirstChild("Map"); if not map then return end
		for _, obj in ipairs(map:GetDescendants()) do
			if obj:IsA("BasePart") then
				if originalMaterials[obj] == nil then originalMaterials[obj] = obj.Material end
				pcall(function() obj.Material = Enum.Material.SmoothPlastic end)
			end
		end
	end)
end

restoreTextures = function()
	pcall(function()
		for obj, mat in pairs(originalMaterials) do if obj and obj.Parent then pcall(function() obj.Material = mat end) end end
		table.clear(originalMaterials)
	end)
end

-- ================= AUTO LOW QUALITY =================
safeLoop(function()
	if not CONFIG.autoLowQualityOnNextbot then
		if State.AutoLowQualityActive then State.AutoLowQualityActive = false; pcall(applyLowQualityExtras) end
		return
	end
	local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local nb, dist = findNearestNextbot(hrp.Position)
	local should = nb ~= nil and dist <= CONFIG.autoLowQualityRadius
	if should ~= State.AutoLowQualityActive then
		State.AutoLowQualityActive = should
		pcall(applyLowQualityExtras)
		if should then notify("Auto Low Quality", "Nextbot dekat! Low Quality aktif.", 2) end
	end
end, 0.5)

-- ================= SAFEZONE ESP =================
local function updateSafeZoneEsp()
	local pg = lp:FindFirstChild("PlayerGui"); if not pg then return end
	local sg = pg:FindFirstChild("AtomicSafeZone_ESP")
	if not CONFIG.safeZoneEspEnabled then if sg then pcall(function() sg:Destroy() end) end; return end
	if not sg then
		sg = Instance.new("ScreenGui"); sg.Name = "AtomicSafeZone_ESP"; sg.ResetOnSpawn = false; sg.IgnoreGuiInset = true; sg.DisplayOrder = 9997; sg.Parent = pg
	end
	local seen = {}; local parts = {}
	pcall(function()
		local map = WS:FindFirstChild("Map"); if not map then return end
		local folder = map:FindFirstChild("SafeZones")
		if folder then
			for _, obj in ipairs(folder:GetDescendants()) do
				if obj:IsA("BasePart") and not seen[obj] then seen[obj] = true; table.insert(parts, obj) end
			end
		end
		for _, obj in ipairs(map:GetDescendants()) do
			if obj:IsA("BasePart") and not seen[obj] then
				local nm = obj.Name
				if nm and nm:lower():find("safezone") then seen[obj] = true; table.insert(parts, obj) end
			end
		end
	end)
	local myChar = lp.Character; local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart"); local myPos = myRoot and myRoot.Position
	for _, part in ipairs(parts) do
		local bb = part:FindFirstChild("SafeZoneESP_Billboard")
		if not bb then
			bb = Instance.new("BillboardGui"); bb.Name = "SafeZoneESP_Billboard"; bb.AlwaysOnTop = true; bb.Size = UDim2.new(0, 160, 0, 40); bb.StudsOffset = Vector3.new(0, 3, 0); bb.Adornee = part; bb.Parent = part
			local lbl = Instance.new("TextLabel"); lbl.Name = "SZLabel"; lbl.Size = UDim2.new(1, 0, 0, 24); lbl.BackgroundTransparency = 1; lbl.Text = "🛡 SAFE ZONE"; lbl.TextColor3 = CONFIG.safeZoneEspColor; lbl.TextStrokeTransparency = 0.15; lbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); lbl.Font = Enum.Font.GothamBlack; lbl.TextSize = 14; lbl.Parent = bb
			local distLbl = Instance.new("TextLabel"); distLbl.Name = "SZDist"; distLbl.Size = UDim2.new(1, 0, 0, 16); distLbl.Position = UDim2.new(0, 0, 0, 24); distLbl.BackgroundTransparency = 1; distLbl.Text = ""; distLbl.TextColor3 = CONFIG.safeZoneEspColor; distLbl.TextStrokeTransparency = 0.2; distLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); distLbl.Font = Enum.Font.GothamBold; distLbl.TextSize = 12; distLbl.Parent = bb
		else
			local lbl = bb:FindFirstChild("SZLabel"); local distLbl = bb:FindFirstChild("SZDist")
			if lbl then lbl.TextColor3 = CONFIG.safeZoneEspColor end
			if distLbl then distLbl.TextColor3 = CONFIG.safeZoneEspColor; if myPos then local d = math.floor((part.Position - myPos).Magnitude + 0.5); distLbl.Text = "[" .. d .. "m]" end end
		end
	end
end
safeLoop(function() pcall(updateSafeZoneEsp) end, 0.3)

-- ================= ESP PLAYER & NEXTBOT =================
local MAX_DISTANCE = 5000

local function isPlayerDowned(plr)
	if not plr then return false end
	local ok, result = pcall(function()
		local char = plr.Character; if not char or not char.Parent then return false end
		local h = char:FindFirstChildOfClass("Humanoid"); if not h or h.Health <= 0 then return true end
		if plr:GetAttribute("Downed") == true then return true end
		if char:GetAttribute("Downed") == true then return true end
		return false
	end)
	return ok and result or false
end

local function ensurePlayerBillboard(char)
	if not char or not char.Parent then return false, nil, nil, nil end
	return pcall(function()
		local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"); if not root or not root.Parent then return nil, nil, nil end
		local bb = root:FindFirstChild("PlayerESP_Billboard"); local nameLbl, downedLbl
		if bb and not bb:IsA("BillboardGui") then pcall(function() bb:Destroy() end); bb = nil end
		if not bb then
			bb = Instance.new("BillboardGui"); bb.Name = "PlayerESP_Billboard"; bb.AlwaysOnTop = true; bb.Size = UDim2.new(0, 140, 0, 34); bb.StudsOffset = Vector3.new(0, 3, 0); bb.MaxDistance = MAX_DISTANCE; bb.ResetOnSpawn = false; bb.Adornee = root; bb.Parent = root
			downedLbl = Instance.new("TextLabel"); downedLbl.Name = "DownedLabel"; downedLbl.Size = UDim2.new(1, 0, 0, 18); downedLbl.BackgroundTransparency = 1; downedLbl.Text = "IS DOWNED"; downedLbl.TextColor3 = CONFIG.espDownedColor; downedLbl.TextStrokeTransparency = 0.2; downedLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); downedLbl.Font = Enum.Font.GothamBlack; downedLbl.TextSize = 13; downedLbl.Visible = false; downedLbl.Parent = bb
			nameLbl = Instance.new("TextLabel"); nameLbl.Name = "DisplayName"; nameLbl.Size = UDim2.new(1, 0, 0, 16); nameLbl.Position = UDim2.new(0, 0, 0, 18); nameLbl.BackgroundTransparency = 1; nameLbl.Text = ""; nameLbl.TextColor3 = CONFIG.espAliveColor; nameLbl.TextStrokeTransparency = 0.3; nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); nameLbl.Font = Enum.Font.GothamBold; nameLbl.TextSize = 13; nameLbl.Parent = bb
		else nameLbl = bb:FindFirstChild("DisplayName"); downedLbl = bb:FindFirstChild("DownedLabel") end
		return bb, nameLbl, downedLbl
	end)
end

local function ensureNextbotBillboard(model)
	if not model or not model.Parent then return nil, nil, nil end
	local root = model:FindFirstChild("HumanoidRootPart") or model:FindFirstChild("Head") or model:FindFirstChildWhichIsA("BasePart")
	if not root or not root.Parent then return nil, nil, nil end
	local bb = root:FindFirstChild("NextbotESP_Billboard"); local headerLbl, nameLbl
	if bb and not bb:IsA("BillboardGui") then pcall(function() bb:Destroy() end); bb = nil end
	if not bb then
		bb = Instance.new("BillboardGui"); bb.Name = "NextbotESP_Billboard"; bb.AlwaysOnTop = true; bb.Size = UDim2.new(0, 200, 0, 40); bb.StudsOffset = Vector3.new(0, 4, 0); bb.MaxDistance = MAX_DISTANCE; bb.ResetOnSpawn = false; bb.Adornee = root; bb.Parent = root
		headerLbl = Instance.new("TextLabel"); headerLbl.Name = "NextbotHeader"; headerLbl.Size = UDim2.new(1, 0, 0, 14); headerLbl.BackgroundTransparency = 1; headerLbl.Text = "Nextbot! ⚠️"; headerLbl.TextColor3 = Color3.fromRGB(255, 60, 60); headerLbl.TextStrokeTransparency = 0.15; headerLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); headerLbl.Font = Enum.Font.GothamBlack; headerLbl.TextSize = 12; headerLbl.Parent = bb
		nameLbl = Instance.new("TextLabel"); nameLbl.Name = "NextbotLine"; nameLbl.Size = UDim2.new(1, 0, 0, 18); nameLbl.Position = UDim2.new(0, 0, 0, 16); nameLbl.BackgroundTransparency = 1; nameLbl.Text = ""; nameLbl.TextColor3 = CONFIG.nextbotEspColor; nameLbl.TextStrokeTransparency = 0.15; nameLbl.TextStrokeColor3 = Color3.fromRGB(0, 0, 0); nameLbl.Font = Enum.Font.GothamBlack; nameLbl.TextSize = 14; nameLbl.Parent = bb
	else headerLbl = bb:FindFirstChild("NextbotHeader"); nameLbl = bb:FindFirstChild("NextbotLine") end
	return bb, headerLbl, nameLbl
end

local function updateNextbotEsp()
	if not CONFIG.nextbotEspEnabled then
		pcall(function()
			local playersFolder = WS:FindFirstChild("Players"); if not playersFolder then return end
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
	local myChar = lp.Character; local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart"); local myPos = myRoot and myRoot.Position
	pcall(function()
		local playersFolder = WS:FindFirstChild("Players"); if not playersFolder then return end
		for _, obj in ipairs(playersFolder:GetChildren()) do
			if isNextbot(obj) then
				local bb, headerLbl, nameLbl = ensureNextbotBillboard(obj)
				if bb and headerLbl and nameLbl then
					if headerLbl.Text ~= "Nextbot! ⚠️" then headerLbl.Text = "Nextbot! ⚠️" end
					headerLbl.TextColor3 = CONFIG.nextbotEspColor
					local nm = obj.Name; if not nm or nm == "" then nm = "Unknown" end
					local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Head")
					local distText = "[?m]"
					if myPos and root then local d = math.floor((root.Position - myPos).Magnitude + 0.5); distText = string.format("[%dm]", d) end
					local line = string.format('"%s" %s', nm, distText)
					if nameLbl.Text ~= line then nameLbl.Text = line end
					nameLbl.TextColor3 = CONFIG.nextbotEspColor
				end
			end
		end
	end)
end
safeLoop(function() pcall(updateNextbotEsp) end, 0.2)

-- ================= NEXTBOT WARNING =================
safeLoop(function()
	if not CONFIG.nextbotWarnNotifyEnabled then return end
	local char = lp.Character; if not char then return end
	local hrp = char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
	local myPos = hrp.Position
	pcall(function()
		local playersFolder = WS:FindFirstChild("Players"); if not playersFolder then return end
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
								if toMe.Magnitude > 0.1 then toMe = toMe.Unit; approaching = (move:Dot(toMe) > 0) end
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
	local cam = workspace.CurrentCamera; if not cam then return nil end
	local pg = lp:FindFirstChild("PlayerGui"); if not pg then return nil end
	local sg = pg:FindFirstChild("AtomicESP_Extras")
	if not sg then
		sg = Instance.new("ScreenGui"); sg.Name = "AtomicESP_Extras"; sg.ResetOnSpawn = false; sg.IgnoreGuiInset = true; sg.DisplayOrder = 9998; sg.Parent = pg
	end
	local key = "Tracer_" .. player.Name
	local line = sg:FindFirstChild(key)
	if not line then
		line = Instance.new("Frame"); line.Name = key; line.BackgroundColor3 = CONFIG.tracerColor; line.BorderSizePixel = 0; line.AnchorPoint = Vector2.new(0.5, 1); line.Parent = sg
	end
	return line
end

local function ensureBox(player)
	if not CONFIG.boxEspEnabled then return nil end
	local pg = lp:FindFirstChild("PlayerGui"); if not pg then return nil end
	local sg = pg:FindFirstChild("AtomicESP_Extras")
	if not sg then
		sg = Instance.new("ScreenGui"); sg.Name = "AtomicESP_Extras"; sg.ResetOnSpawn = false; sg.IgnoreGuiInset = true; sg.DisplayOrder = 9998; sg.Parent = pg
	end
	local key = "Box_" .. player.Name
	local box = sg:FindFirstChild(key)
	if not box then
		box = Instance.new("Frame"); box.Name = key; box.BackgroundColor3 = CONFIG.boxColor; box.BackgroundTransparency = CONFIG.boxTransparency; box.BorderSizePixel = 0; box.AnchorPoint = Vector2.new(0.5, 0.5); box.Parent = sg
		local stroke = Instance.new("UIStroke"); stroke.Name = "BoxStroke"; stroke.Color = CONFIG.boxColor; stroke.Thickness = CONFIG.boxThickness; stroke.Parent = box
	end
	return box
end

local function updateTracer(player, char)
	if not CONFIG.tracerEspEnabled then return end
	local cam = workspace.CurrentCamera; local pg = lp:FindFirstChild("PlayerGui"); local sg = pg and pg:FindFirstChild("AtomicESP_Extras")
	if not cam or not sg then return end
	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"); if not root then return end
	local pos, onScreen = cam:WorldToViewportPoint(root.Position)
	if not onScreen then local old = sg:FindFirstChild("Tracer_" .. player.Name); if old then old.Visible = false end; return end
	local vp = cam.ViewportSize; local startX = vp.X * 0.5; local startY = vp.Y
	local dx = pos.X - startX; local dy = pos.Y - startY; local dist = math.sqrt(dx * dx + dy * dy); local angle = math.atan2(dy, dx)
	local line = ensureTracer(player); if not line then return end
	line.Visible = true; line.BackgroundColor3 = CONFIG.tracerColor; line.Size = UDim2.new(0, dist, 0, CONFIG.tracerThickness); line.Position = UDim2.new(0, startX, 0, startY); line.Rotation = math.deg(angle)
end

local function updateBox(player, char)
	if not CONFIG.boxEspEnabled then return end
	local cam = workspace.CurrentCamera; if not cam then return end
	local root = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"); if not root then return end
	local pos, onScreen = cam:WorldToViewportPoint(root.Position)
	if not onScreen then
		local pg = lp:FindFirstChild("PlayerGui"); local sg = pg and pg:FindFirstChild("AtomicESP_Extras")
		local old = sg and sg:FindFirstChild("Box_" .. player.Name); if old then old.Visible = false end; return
	end
	local head = char:FindFirstChild("Head"); local topPart = head or root
	local bottomPos = root.Position - Vector3.new(0, 3, 0); local topPos = topPart.Position + Vector3.new(0, 0.5, 0)
	local topScreen = cam:WorldToViewportPoint(topPos); local bottomScreen = cam:WorldToViewportPoint(bottomPos)
	if not topScreen or not bottomScreen then return end
	local boxHeight = math.abs(bottomScreen.Y - topScreen.Y); local boxWidth = boxHeight * 0.6; local centerY = (topScreen.Y + bottomScreen.Y) / 2
	local box = ensureBox(player); if not box then return end
	box.Visible = true; box.BackgroundColor3 = CONFIG.boxColor; box.BackgroundTransparency = CONFIG.boxTransparency; box.Size = UDim2.new(0, boxWidth, 0, boxHeight); box.Position = UDim2.new(0, pos.X, 0, centerY)
	local stroke = box:FindFirstChild("BoxStroke"); if stroke then stroke.Color = CONFIG.boxColor; stroke.Thickness = CONFIG.boxThickness end
end

local function updateDistance(player, char, nameLbl)
	if not CONFIG.distanceEspEnabled then return end
	local cam = workspace.CurrentCamera; local myChar = lp.Character; local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local theirRoot = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
	if not cam or not myRoot or not theirRoot then return end
	local dist = (myRoot.Position - theirRoot.Position).Magnitude
	nameLbl.Text = string.format("%s [%dm]", nameLbl.Text:gsub("%s*%[%d+m%]$", ""), math.floor(dist))
end

updateAllPlayerEsp = function()
	if not CONFIG.playerEspEnabled and not CONFIG.tracerEspEnabled and not CONFIG.boxEspEnabled and not CONFIG.distanceEspEnabled then
		pcall(function()
			for char, data in pairs(playerEspChars) do if data.billboard and data.billboard.Parent then pcall(function() data.billboard:Destroy() end) end end
			playerEspChars = {}
			local pg = lp:FindFirstChild("PlayerGui"); local sg = pg and pg:FindFirstChild("AtomicESP_Extras"); if sg then sg:Destroy() end
		end)
		return
	end
	pcall(function()
		local activeChars = {}
		for _, plr in ipairs(Players:GetPlayers()) do
			if plr ~= lp then
				pcall(function()
					local char = plr.Character; if not char or not char.Parent then return end
					activeChars[char] = true
					local downed = isPlayerDowned(plr)
					if CONFIG.playerEspEnabled then
						local ok, bb, nameLbl, downedLbl = ensurePlayerBillboard(char)
						if ok and bb and nameLbl and downedLbl and nameLbl.Parent and downedLbl.Parent then
							nameLbl.Text = (plr.DisplayName and plr.DisplayName ~= "") and plr.DisplayName or plr.Name
							nameLbl.TextColor3 = downed and CONFIG.espDownedColor or CONFIG.espAliveColor
							downedLbl.TextColor3 = CONFIG.espDownedColor
							downedLbl.Visible = downed
							if CONFIG.distanceEspEnabled then updateDistance(plr, char, nameLbl) end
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
	end)
end

safeLoop(function()
	if CONFIG.playerEspEnabled or CONFIG.tracerEspEnabled or CONFIG.boxEspEnabled or CONFIG.distanceEspEnabled then pcall(updateAllPlayerEsp) end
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
		if heal and heal:IsA("GuiButton") and heal.Visible then cachedHealBtn = heal; return heal end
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
	local btn = findHealIcon(); if not btn then return end
	lastClick = now
	clickHealButton(btn)
end, 0.1)

-- ================= INFINITE SLIDE =================
pcall(function()
	getgenv().NeoInfSlide = CONFIG.infSlideEnabled
	getgenv().NeoInfSlideBoost = CONFIG.infSlideBoost
	local DEFAULT_FRICTION = 5
	local lastFriction = nil
	local movementHooked, movementOldUpdate = false, nil

	local function movementValueSet(movementType, value)
		if type(firesignal) ~= "function" then return end
		pcall(function()
			local character = lp.Character; if not character then return end
			local tag = character:GetAttribute("Tag"); if not tag then return end
			local remote = getgenv().NeoEventsProxy and getgenv().NeoEventsProxy.CharacterTask
			if not remote then return end
			firesignal(remote.OnClientEvent, tag, "ModifyMovement", { movementType, value })
		end)
	end

	local function movementStep(self)
		if not self then return end
		local state = self.State; local desiredFriction = nil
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
		local ok, Movement = pcall(function() return require(ReplicatedStorage.Objects.Game.Character.Client.Movement) end)
		if not ok or type(Movement) ~= "table" or Movement.Update == nil then return false end
		if movementOldUpdate then return true end
		movementOldUpdate = Movement.Update
		Movement.Update = function(self, ...) pcall(movementOldUpdate, self, ...); pcall(movementStep, self) end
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

	pcall(function() task.spawn(function() task.wait(1); movementEnsureHook() end) end)
	pcall(function()
		lp.CharacterAdded:Connect(function() lastFriction = nil; task.wait(0.5); pcall(function() movementEnsureHook() end) end)
	end)
end)

-- ================= BODY PARTS =================
local function getVisualHumanoid()
	local rigs = WS:FindFirstChild("Rigs")
	local visualRig = rigs and rigs:FindFirstChild(lp.Name)
	local h = visualRig and visualRig:FindFirstChildOfClass("Humanoid")
	return visualRig, h
end

local function hideOneHead(head)
	if not head or not head:IsA("BasePart") then return end
	if savedHeadLTM[head] == nil then savedHeadLTM[head] = head.LocalTransparencyModifier end
	head.LocalTransparencyModifier = 1
	for _, child in ipairs(head:GetChildren()) do
		if child:IsA("Decal") or child:IsA("Texture") then
			if savedFaceTrans[child] == nil then savedFaceTrans[child] = child.Transparency end
			child.Transparency = 1
		end
	end
end

local function restoreOneHead(head)
	if not head or not head:IsA("BasePart") then return end
	local saved = savedHeadLTM[head]
	if saved ~= nil then head.LocalTransparencyModifier = saved; savedHeadLTM[head] = nil
	else head.LocalTransparencyModifier = 0 end
	for _, child in ipairs(head:GetChildren()) do
		if child:IsA("Decal") or child:IsA("Texture") then
			local s = savedFaceTrans[child]
			if s ~= nil then child.Transparency = s; savedFaceTrans[child] = nil end
		end
	end
end

local function resolveHeads()
	headCache = {}
	local seen = {}
	local function add(h)
		if h and h:IsA("BasePart") and not seen[h] then
			seen[h] = true; headCache[#headCache + 1] = h
			if savedHeadLTM[h] == nil then hideOneHead(h) end
		end
	end
	local visualRig = getVisualHumanoid()
	if visualRig then add(visualRig:FindFirstChild("Head")) end
	local char = lp.Character
	if char then add(char:FindFirstChild("Head")) end
	pcall(function()
		local rigs = WS:FindFirstChild("Rigs")
		local myRig = rigs and rigs:FindFirstChild(lp.Name)
		if myRig then add(myRig:FindFirstChild("Head")) end
	end)
end

local function applyHeadlessToAllHeads()
	local now = os.clock()
	if now - headResolvedAt > 0.5 then headResolvedAt = now; resolveHeads() end
	for i = 1, #headCache do
		local h = headCache[i]
		if h.Parent and h.LocalTransparencyModifier ~= 1 then h.LocalTransparencyModifier = 1 end
	end
end

local function restoreAllHeads()
	for head, _ in pairs(savedHeadLTM) do pcall(function() restoreOneHead(head) end) end
	savedHeadLTM = {}; savedFaceTrans = {}
	pcall(function()
		local visualRig = getVisualHumanoid()
		if visualRig then local h = visualRig:FindFirstChild("Head"); if h then h.LocalTransparencyModifier = 0 end end
		local char = lp.Character
		if char then local h = char:FindFirstChild("Head"); if h then h.LocalTransparencyModifier = 0 end end
	end)
end

local function stopHeadlessLoop()
	if headlessLoopConn then pcall(function() headlessLoopConn:Disconnect() end); headlessLoopConn = nil end
	if headlessCharConn then pcall(function() headlessCharConn:Disconnect() end); headlessCharConn = nil end
end

local function startHeadlessLoop()
	stopHeadlessLoop()
	headResolvedAt = -1
	headlessLoopConn = RunService.RenderStepped:Connect(function()
		if not CONFIG.headlessEnabled then return end
		applyHeadlessToAllHeads()
	end)
	headlessCharConn = lp.CharacterAdded:Connect(function()
		task.wait(0.3)
		if CONFIG.headlessEnabled then applyHeadlessToAllHeads() end
	end)
end

applyHeadless = function(enabled)
	CONFIG.headlessEnabled = enabled
	if enabled then
		applyHeadlessToAllHeads(); startHeadlessLoop()
		notify("Headless", "Headless applied (local).", 2)
	else
		stopHeadlessLoop(); restoreAllHeads()
		notify("Headless", "Headless restored.", 2)
	end
end

local KORBLOX_MESH = "rbxassetid://902942096"
local KORBLOX_TEX = "rbxassetid://902843398"

local function applyKorbloxOnce()
	local visualRig = getVisualHumanoid()
	local leg = visualRig and visualRig:FindFirstChild("Right Leg")
	if not (leg and leg:IsA("BasePart")) then return false end
	local m = leg:FindFirstChild("NeoKorblox")
	if not m then
		m = Instance.new("SpecialMesh"); m.Name = "NeoKorblox"; m.MeshType = Enum.MeshType.FileMesh; m.Parent = leg
	end
	if m.MeshId ~= KORBLOX_MESH then m.MeshId = KORBLOX_MESH end
	if m.TextureId ~= KORBLOX_TEX then m.TextureId = KORBLOX_TEX end
	return true
end

local function removeKorblox()
	pcall(function()
		local visualRig = getVisualHumanoid()
		local leg = visualRig and visualRig:FindFirstChild("Right Leg")
		local m = leg and leg:FindFirstChild("NeoKorblox")
		if m then m:Destroy() end
	end)
end

applyKorblox = function(enabled)
	CONFIG.korbloxEnabled = enabled
	if korbloxLoop then pcall(task.cancel, korbloxLoop); korbloxLoop = nil end
	if enabled then
		if not applyKorbloxOnce() then
			CONFIG.korbloxEnabled = false
			notify("Korblox", "Right Leg not found on visual rig.", 3); return
		end
		korbloxLoop = task.spawn(function()
			while CONFIG.korbloxEnabled do task.wait(1); pcall(applyKorbloxOnce) end
		end)
		notify("Korblox", "Korblox Right Leg applied.", 2)
	else removeKorblox(); notify("Korblox", "Korblox restored.", 2) end
end

-- ================= TAB: MISC =================
do
	local AvatarSec = MischTab:Section({ Title = "Avatar Change", Side = "Left", Collapsed = false })
	local AvatarUsername = ""
	AvatarSec:Input({ Title = "Username", Placeholder = "Enter Roblox username...", ClearTextOnFocus = false, Callback = function(value) AvatarUsername = tostring(value or ""):match("^%s*(.-)%s*$") end })
	local function SetAvatarStatus(msg) notify("Avatar", msg, 3) end
	local function ApplyAvatar()
		if AvatarUsername == "" then SetAvatarStatus("Enter username first."); return end
		local rig, visHum = getVisualHumanoid()
		if not rig or not visHum then SetAvatarStatus("Visual R6 rig not found."); return end
		if visHum.RigType ~= Enum.HumanoidRigType.R6 then SetAvatarStatus("Rig is not R6."); return end
		SetAvatarStatus("Loading " .. AvatarUsername .. "...")
		local ok, uid = pcall(function() return Players:GetUserIdFromNameAsync(AvatarUsername) end)
		if not ok then SetAvatarStatus("User not found."); return end
		local ok2, desc = pcall(function() return Players:GetHumanoidDescriptionFromUserId(uid) end)
		if not ok2 then SetAvatarStatus("Failed to load avatar."); return end
		local ok3 = pcall(function() visHum:ApplyDescriptionReset(desc) end)
		if not ok3 then SetAvatarStatus("Failed to apply avatar."); return end
		SetAvatarStatus("Avatar " .. AvatarUsername .. " applied!")
	end
	AvatarSec:Button({ Title = "Apply Avatar", Justify = "Center", Callback = ApplyAvatar })

	local BodySec = MischTab:Section({ Title = "Custom Body Parts", Side = "Right", Collapsed = false })
	local headlessToggle = BodySec:Toggle({
		Title = "Headless Invisible Head", Desc = "Hide head locally (survives first-person).",
		Value = CONFIG.headlessEnabled,
		Callback = function(enabled)
			pcall(function() applyHeadless(enabled) end)
			if not enabled then pcall(function() headlessToggle:SetValue(false) end) end
		end
	})
	local korbloxToggle = BodySec:Toggle({
		Title = "Korblox Right Leg", Desc = "Apply Korblox mesh to visual rig right leg.",
		Value = CONFIG.korbloxEnabled,
		Callback = function(enabled)
			pcall(function() applyKorblox(enabled) end)
			if not enabled then pcall(function() korbloxToggle:SetValue(false) end) end
		end
	})
end

-- 2. Game Timer HUD (ROUND_TIMER_EXACT)
do
	local TimerSection = MischTab:Section({ Title = "Game Timer HUD", Side = "Left", Collapsed = false })
	local ROUND_TIMER_EXACT = { RoundTimer = true, IngameRoundTimer = true, IntermissionTimer = true }
	local timerForceOn = false
	local timerConn = nil

	local function forceNodeVisible(inst)
		if not inst then return end
		pcall(function() if inst:IsA("LayerCollector") or inst:IsA("ScreenGui") then inst.Enabled = true end end)
		pcall(function() if inst:IsA("GuiObject") then inst.Visible = true end end)
	end

	local function forceRoundTimerOnly(inst)
		forceNodeVisible(inst)
		local p = inst.Parent; local g = 0
		while p and g < 14 do
			forceNodeVisible(p)
			if p:IsA("ScreenGui") or p:IsA("LayerCollector") then break end
			p = p.Parent; g = g + 1
		end
		pcall(function()
			for _, d in ipairs(inst:GetDescendants()) do
				if d.Name == "Timer" and d:IsA("TextLabel") then forceNodeVisible(d) end
			end
		end)
	end

	local function scanAndForceTimers()
		local pg = lp:FindFirstChild("PlayerGui"); if not pg then return 0 end
		local n = 0
		for _, d in ipairs(pg:GetDescendants()) do
			if ROUND_TIMER_EXACT[d.Name] then forceRoundTimerOnly(d); n = n + 1 end
		end
		return n
	end

	local function setTimerForce(state)
		timerForceOn = state
		if timerConn then pcall(function() timerConn:Disconnect() end); timerConn = nil end
		if not state then return end
		scanAndForceTimers()
		local acc = 0
		timerConn = RunService.Heartbeat:Connect(function(dt)
			if not timerForceOn then return end
			acc = acc + dt
			if acc < 0.25 then return end
			acc = 0
			scanAndForceTimers()
		end)
	end
	setTimerForce = setTimerForce

	TimerSection:Paragraph({ Title = "Round Timer Only", Desc = "Shows ONLY the round timer counter (RoundTimer / IngameRoundTimer) — not the whole HUD." })
	local timerToggle = TimerSection:Toggle({
		Title = "Show Round Timer Always", Value = CONFIG.timerHudState,
		Callback = function(state) CONFIG.timerHudState = state; setTimerForce(state) end
	})
	UI_MAP.timerHudState = timerToggle
	TimerSection:Button({ Title = "Force Round Timer Once", Callback = function()
		local n = scanAndForceTimers(); notify("Timer", "Forced " .. tostring(n) .. " timer(s).", 2)
	end })
end

-- 3. Server Control
do
	local ServerSection = MischTab:Section({ Title = "Server Control", Side = "Right", Collapsed = false })
	local function doRejoin()
		if CONFIG.confirmRejoin then
			confirmDialog("Rejoin Server", "Are you sure?", {
				{ Title = "Yes", Variant = "Primary", Callback = function() pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) end },
				{ Title = "Cancel", Variant = "Tertiary", Callback = function() end },
			})
		else pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end) end
	end
	local function doServerHop()
		task.spawn(function()
			local ok, result = pcall(function()
				local url = string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId)
				local body = game:HttpGet(url)
				local data = HttpService:JSONDecode(body)
				local servers = data and data.data or {}
				for _, s in ipairs(servers) do
					if s.id and s.playing and s.maxPlayers and s.playing < s.maxPlayers and s.id ~= game.JobId then return s end
				end
				return nil
			end)
			if ok and result then
				local function go() notify("Server Hop", "Teleporting...", 3); pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, result.id, lp) end) end
				if CONFIG.confirmRejoin then
					confirmDialog("Server Hop", "Teleport to another server?", {
						{ Title = "Yes", Variant = "Primary", Callback = go },
						{ Title = "Cancel", Variant = "Tertiary", Callback = function() end },
					})
				else go() end
			else notify("Server Hop", "No free server found.", 3) end
		end)
	end
	ServerSection:Paragraph({ Title = "Current Server", Desc = "JobId: " .. tostring(game.JobId) .. "\nPlaceId: " .. tostring(game.PlaceId) })
	ServerSection:Button({ Title = "Rejoin Server", Callback = doRejoin })
	ServerSection:Button({ Title = "Server Hop", Callback = doServerHop })
	ServerSection:Button({ Title = "Copy JobId", Callback = function() local ok = copyToClipboard(game.JobId); notify("Copied", ok and "JobId copied." or "Failed.", 2) end })
	ServerSection:Button({ Title = "Copy PlaceId", Callback = function() local ok = copyToClipboard(tostring(game.PlaceId)); notify("Copied", ok and "PlaceId copied." or "Failed.", 2) end })
end

-- 4. TP to Player
do
	local TpSection = MischTab:Section({ Title = "Teleport to Player", Side = "Right", Collapsed = false })
	local selectedName = nil; local followEnabled = false
	local function refreshList()
		local names = {}
		for _, plr in ipairs(Players:GetPlayers()) do if plr ~= lp then table.insert(names, plr.Name) end end
		return names
	end
	TpSection:Dropdown({ Title = "Select Player", Values = refreshList(), Value = nil, AllowNone = true, Callback = function(v) selectedName = v end })
	TpSection:Button({ Title = "Refresh Player List", Callback = function() local names = refreshList(); notify("Player List", #names .. " players.", 2) end })
	TpSection:Button({ Title = "TP to Player", Callback = function()
		if not selectedName then notify("TP", "Select a player.", 2); return end
		local target = Players:FindFirstChild(selectedName)
		if not target or not target.Character then notify("TP", "Target not found.", 2); return end
		local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
		local theirHrp = target.Character:FindFirstChild("HumanoidRootPart")
		if myHrp and theirHrp then pcall(function() myHrp.CFrame = theirHrp.CFrame + Vector3.new(0, 3, 0) end); notify("TP", "Teleported to " .. selectedName, 2) end
	end })
	TpSection:Toggle({ Title = "Follow Player", Desc = "Lock HRP to target HRP every frame.", Value = false, Callback = function(v)
		followEnabled = v; followTarget = v and selectedName or nil
		if followConn then pcall(function() followConn:Disconnect() end); followConn = nil end
		if v then
			followConn = RunService.Heartbeat:Connect(function()
				if not followEnabled then return end
				local target = followTarget and Players:FindFirstChild(followTarget)
				local theirHrp = target and target.Character and target.Character:FindFirstChild("HumanoidRootPart")
				local myHrp = lp.Character and lp.Character:FindFirstChild("HumanoidRootPart")
				if theirHrp and myHrp then pcall(function() myHrp.CFrame = theirHrp.CFrame + Vector3.new(0, 3, 0) end) end
			end)
		end
	end })
end

-- 5. Keybind Manager
do
	local KeySection = MischTab:Section({ Title = "Keybind Manager", Side = "Left", Collapsed = false })
	local function applyKeybind(action, keyName)
		KEYBINDS[action] = keyName
		if keybindConns[action] then pcall(function() keybindConns[action]:Disconnect() end); keybindConns[action] = nil end
		local keyCode = Enum.KeyCode[keyName]; if not keyCode then return end
		keybindConns[action] = UserInputService.InputBegan:Connect(function(input, gpe)
			if gpe then return end
			if input.KeyCode ~= keyCode then return end
			if action == "antiBot" then CONFIG.antiBotEnabled = not CONFIG.antiBotEnabled; notify("Anti Nextbot", CONFIG.antiBotEnabled and "ON" or "OFF", 2)
			elseif action == "autoFarm" then CONFIG.farmEnabled = not CONFIG.farmEnabled; notify("Auto Farm", CONFIG.farmEnabled and "ON" or "OFF", 2)
			elseif action == "spawnPart" then
				CONFIG.spawnPartEnabled = not CONFIG.spawnPartEnabled
				if CONFIG.spawnPartEnabled then pcall(createSpawnPart); task.wait(0.2); pcall(tpToSpawn) end
				notify("Spawn Part", CONFIG.spawnPartEnabled and "ON" or "OFF", 2)
			elseif action == "timerHud" then
				if setTimerForce then local n = not (CONFIG.timerHudState == true); CONFIG.timerHudState = n; setTimerForce(n); notify("Timer HUD", n and "ON" or "OFF", 2) end
			elseif action == "holdJumpBtn" then CONFIG.holdJumpButtonEnabled = not CONFIG.holdJumpButtonEnabled; notify("Hold Jump Button", CONFIG.holdJumpButtonEnabled and "ON" or "OFF", 2)
			elseif action == "espPlayer" then CONFIG.playerEspEnabled = not CONFIG.playerEspEnabled; pcall(updateAllPlayerEsp); notify("ESP Player", CONFIG.playerEspEnabled and "ON" or "OFF", 2) end
		end)
	end
	local function makeInput(title, action, defaultKey)
		KeySection:Input({ Title = title, Placeholder = "Example: F1 / G / H", ClearTextOnFocus = false, Callback = function(value)
			local keyName = tostring(value or ""):upper():gsub("%s", "")
			if keyName == "" then return end
			if not Enum.KeyCode[keyName] then notify("Keybind", "Invalid key: " .. keyName, 2); return end
			applyKeybind(action, keyName); notify("Keybind", title .. " → " .. keyName, 2)
		end })
		applyKeybind(action, defaultKey)
	end
	makeInput("Anti Nextbot Key", "antiBot", KEYBINDS.antiBot)
	makeInput("Auto Farm Key", "autoFarm", KEYBINDS.autoFarm)
	makeInput("Spawn Part Key", "spawnPart", KEYBINDS.spawnPart)
	makeInput("Timer HUD Key", "timerHud", KEYBINDS.timerHud)
	makeInput("Hold Jump Button Key", "holdJumpBtn", KEYBINDS.holdJumpBtn)
	makeInput("ESP Player Key", "espPlayer", KEYBINDS.espPlayer)
end

-- 6. Round HUD
do
	local RoundSection = MischTab:Section({ Title = "Round HUD", Side = "Right", Collapsed = false })
	local roundHudState = { enabled = false }
	local rGui, uiRoundP, uiRoundA, uiRoundB, uiRoundC = nil, nil, nil, nil, nil
	local frames, fpsAvg, hudAcc = 0, 1/60, 0
	local dAlive, dDowned, dBots = 0, 0, 0
	local function ensureRoundGui()
		if rGui and rGui.Parent then return end
		if rGui then pcall(function() rGui:Destroy() end) end
		rGui = Instance.new("ScreenGui"); rGui.Name = "AtomicRoundHUD_Gui"; rGui.ResetOnSpawn = false; rGui.DisplayOrder = 999998; rGui.IgnoreGuiInset = true
		local okp = pcall(function() rGui.Parent = (gethui and gethui()) or game:GetService("CoreGui") end)
		if not okp or not rGui.Parent then rGui.Parent = lp:WaitForChild("PlayerGui") end
		uiRoundP = Instance.new("Frame"); uiRoundP.Name = "RoundPanel"; uiRoundP.Position = UDim2.new(0, 12, 0, 12); uiRoundP.Size = UDim2.new(0, 240, 0, 90); uiRoundP.BackgroundColor3 = Color3.fromRGB(0, 0, 0); uiRoundP.BackgroundTransparency = 0.35; uiRoundP.BorderSizePixel = 0; uiRoundP.Visible = false; uiRoundP.Parent = rGui
		Instance.new("UICorner", uiRoundP).CornerRadius = UDim.new(0, 8)
		local stroke = Instance.new("UIStroke", uiRoundP); stroke.Color = Color3.fromRGB(255, 255, 255); stroke.Thickness = 1.2; stroke.Transparency = 0.5
		local function mkLbl(y)
			local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.Position = UDim2.new(0, 12, 0, y); l.Size = UDim2.new(1, -24, 0, 24); l.TextColor3 = Color3.fromRGB(255, 255, 255); l.TextSize = 16; l.Font = Enum.Font.GothamBold; l.TextXAlignment = Enum.TextXAlignment.Left; l.Parent = uiRoundP; return l
		end
		uiRoundA = mkLbl(8); uiRoundB = mkLbl(34); uiRoundC = mkLbl(60)
	end
	local function refreshRoundData()
		local alive, downed, bots = 0, 0, 0
		local pf = WS:FindFirstChild("Players")
		if pf then
			for _, m in ipairs(pf:GetChildren()) do
				if m:GetAttribute("Team") == "Nextbot" then bots = bots + 1
				else
					local st = m:GetAttribute("State")
					if st == "Downed" or st == "Dead" then downed = downed + 1 else alive = alive + 1 end
				end
			end
		end
		dAlive, dDowned, dBots = alive, downed, bots
	end
	RunService.RenderStepped:Connect(function(dt)
		frames = frames + 1; fpsAvg = fpsAvg * 0.9 + dt * 0.1
		if not roundHudState.enabled then if rGui then pcall(function() rGui:Destroy() end); rGui = nil end; return end
		ensureRoundGui()
		hudAcc = hudAcc + dt
		if hudAcc >= 0.2 then hudAcc = 0; pcall(refreshRoundData) end
		if uiRoundP then
			uiRoundP.Visible = roundHudState.enabled
			if roundHudState.enabled then
				uiRoundA.Text = string.format("ALIVE %d  DOWNED %d", dAlive, dDowned)
				uiRoundB.Text = string.format("NEXTBOTS %d", dBots)
				local ping = 0
				pcall(function() ping = math.floor(game:GetService("Stats").Network.ServerStatsItem["Data Ping"]:GetValue()) end)
				uiRoundC.Text = string.format("PING %dms  FPS %d", ping, math.floor(1 / math.max(fpsAvg, 0.001)))
			end
		end
	end)
	RoundSection:Toggle({ Title = "Show Round HUD", Desc = "Show Alive, Downed, Nextbots, Ping, FPS.", Value = false, Callback = function(state) roundHudState.enabled = state == true; ensureRoundGui(); if uiRoundP then uiRoundP.Visible = roundHudState.enabled end end })
end

-- 7. Waypoint System
do
	local WpSec = MischTab:Section({ Title = "Waypoint System", Side = "Left", Collapsed = false })
	for i = 1, 5 do waypoints[i] = nil end
	for i = 1, 5 do
		WpSec:Paragraph({ Title = "Slot " .. i, Desc = "Belum ada waypoint." })
		WpSec:Button({ Title = "Save Pos → Slot " .. i, Callback = function()
			local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if not hrp then notify("Waypoint", "No character.", 2); return end
			waypoints[i] = hrp.CFrame + Vector3.new(0, 3, 0); notify("Waypoint", "Slot " .. i .. " saved.", 2)
		end })
		WpSec:Button({ Title = "TP to Slot " .. i, Callback = function()
			if not waypoints[i] then notify("Waypoint", "Slot " .. i .. " kosong.", 2); return end
			local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
			if hrp then pcall(function() hrp.CFrame = waypoints[i] end); notify("Waypoint", "TP to Slot " .. i, 2) end
		end })
		WpSec:Button({ Title = "Delete Slot " .. i, Callback = function() waypoints[i] = nil; notify("Waypoint", "Slot " .. i .. " deleted.", 2) end })
	end
end

-- 8. SafeZone Manager
do
	local SzSec = MischTab:Section({ Title = "SafeZone Manager", Side = "Right", Collapsed = false })
	local szList = {}
	local function refreshSz()
		szList = {}
		local map = WS:FindFirstChild("Map"); if not map then return end
		local function addFolder(f)
			if not f then return end
			for _, obj in ipairs(f:GetDescendants()) do
				if obj:IsA("BasePart") and obj.CanCollide and not table.find(szList, obj) then table.insert(szList, obj) end
			end
		end
		addFolder(map:FindFirstChild("SafeZones"))
		for _, obj in ipairs(map:GetDescendants()) do
			if obj:IsA("BasePart") and obj.CanCollide and obj.Name and obj.Name:lower():find("safezone") then
				if not table.find(szList, obj) then table.insert(szList, obj) end
			end
		end
	end
	SzSec:Button({ Title = "Refresh SafeZone List", Callback = function() refreshSz(); notify("SafeZone", #szList .. " SafeZone.", 2) end })
	SzSec:Button({ Title = "TP to Nearest SafeZone", Callback = function()
		refreshSz()
		local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
		local best, bestD = nil, math.huge
		for _, p in ipairs(szList) do local d = (p.Position - hrp.Position).Magnitude; if d < bestD then best, bestD = p, d end end
		if best then pcall(function() hrp.CFrame = CFrame.new(best.Position + Vector3.new(0, 3, 0)) end); notify("SafeZone", "TP terdekat.", 2) else notify("SafeZone", "Tidak ada.", 2) end
	end })
	SzSec:Button({ Title = "TP to Farthest SafeZone", Callback = function()
		refreshSz()
		local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
		local best, bestD = nil, -1
		for _, p in ipairs(szList) do local d = (p.Position - hrp.Position).Magnitude; if d > bestD then best, bestD = p, d end end
		if best then pcall(function() hrp.CFrame = CFrame.new(best.Position + Vector3.new(0, 3, 0)) end); notify("SafeZone", "TP terjauh.", 2) else notify("SafeZone", "Tidak ada.", 2) end
	end })
end

-- 9. Teleport History
do
	local HistSec = MischTab:Section({ Title = "Teleport History", Side = "Left", Collapsed = false })
	local prevPos = nil
	HistSec:Button({ Title = "Save Current Pos", Callback = function()
		local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then prevPos = hrp.CFrame; notify("History", "Saved.", 2) end
	end })
	HistSec:Button({ Title = "Back to Previous Pos", Callback = function()
		if not prevPos then notify("History", "Belum ada.", 2); return end
		local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
		if hrp then pcall(function() hrp.CFrame = prevPos end); notify("History", "Back.", 2) end
	end })
end

-- 10. Character Info
do
	local InfoSec = MischTab:Section({ Title = "Character Info", Side = "Right", Collapsed = false })
	local infoLbl = InfoSec:Paragraph({ Title = "Info", Desc = "Loading..." })
	task.spawn(function()
		while running do
			task.wait(0.5)
			local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
			local hum2 = char and char:FindFirstChildOfClass("Humanoid")
			local downed = isCharDownedSafe(char)
			local s
			if hum2 and hrp then
				s = string.format("HP: %d/%d | Speed: %.0f | Jump: %.0f\nPos: %.0f, %.0f, %.0f\nStatus: %s",
					hum2.Health, hum2.MaxHealth, hum2.WalkSpeed, hum2.JumpPower,
					hrp.Position.X, hrp.Position.Y, hrp.Position.Z, downed and "DOWNED" or "ALIVE")
			else s = "Character not loaded." end
			if infoLbl and infoLbl.SetDesc then pcall(function() infoLbl:SetDesc(s) end) end
		end
	end)
end

-- 11. Stats
do
	local StatSec = MischTab:Section({ Title = "Stats", Side = "Left", Collapsed = false })
	local statLbl = StatSec:Paragraph({ Title = "Survival Stats", Desc = "Loading..." })
	task.spawn(function()
		while running do
			task.wait(1)
			local uptime = math.floor(os.clock() - stats.startTime)
			local h = math.floor(uptime / 3600); local m = math.floor((uptime % 3600) / 60); local s = uptime % 60
			local str = string.format("Survival: %02d:%02d:%02d\nEscapes: %d | TPs: %d", h, m, s, stats.escapes, stats.teleports)
			if statLbl and statLbl.SetDesc then pcall(function() statLbl:SetDesc(str) end) end
		end
	end)
end

-- 12. Quick Actions
do
	local QaSec = MischTab:Section({ Title = "Quick Actions", Side = "Right", Collapsed = false })
	QaSec:Button({ Title = "All ESP ON", Callback = function()
		CONFIG.playerEspEnabled = true; CONFIG.nextbotEspEnabled = true; CONFIG.safeZoneEspEnabled = true; CONFIG.tracerEspEnabled = true; CONFIG.boxEspEnabled = true; CONFIG.distanceEspEnabled = true
		pcall(updateAllPlayerEsp); notify("ESP", "Semua ON.", 2)
	end })
	QaSec:Button({ Title = "All ESP OFF", Callback = function()
		CONFIG.playerEspEnabled = false; CONFIG.nextbotEspEnabled = false; CONFIG.safeZoneEspEnabled = false; CONFIG.tracerEspEnabled = false; CONFIG.boxEspEnabled = false; CONFIG.distanceEspEnabled = false
		pcall(updateAllPlayerEsp); notify("ESP", "Semua OFF.", 2)
	end })
	QaSec:Button({ Title = "Copy My Position", Callback = function()
		local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart"); if not hrp then return end
		local s = string.format("%.1f, %.1f, %.1f", hrp.Position.X, hrp.Position.Y, hrp.Position.Z)
		copyToClipboard(s); notify("Position", s, 3)
	end })
	local antiStuckOn = false
	QaSec:Toggle({ Title = "Anti Stuck", Desc = "Auto TP ke SafeZone jika diam > 5 detik.", Value = false, Callback = function(s)
		antiStuckOn = s
		if s then
			task.spawn(function()
				local lastPos = nil; local stillSince = 0
				while antiStuckOn and running do
					task.wait(1)
					local char = lp.Character; local hrp = char and char:FindFirstChild("HumanoidRootPart")
					if hrp then
						if not lastPos or (hrp.Position - lastPos).Magnitude > 1 then lastPos = hrp.Position; stillSince = os.clock()
						elseif os.clock() - stillSince > 5 then
							local map = WS:FindFirstChild("Map")
							if map and map:FindFirstChild("SafeZones") then
								for _, p in ipairs(map.SafeZones:GetDescendants()) do
									if p:IsA("BasePart") and p.CanCollide then
										pcall(function() hrp.CFrame = CFrame.new(p.Position + Vector3.new(0, 3, 0)) end)
										stillSince = os.clock(); break
									end
								end
							end
						end
					end
				end
			end)
		end
	end })
end

-- 13. Debug
do
	local DbgSec = MischTab:Section({ Title = "Debug", Side = "Left", Collapsed = false })
	DbgSec:Toggle({ Title = "Debug Errors", Desc = "Print error ke F9.", Value = CONFIG.debugErrors, Callback = function(s) CONFIG.debugErrors = s end })
end

-- ============================================================
-- TAB: CONFIG
-- ============================================================
do
	local ConfigSection = ConfigTab:Section({ Title = "Config Management", Side = "Left", Collapsed = false })
	local function applyConfig(newCfg)
		if not newCfg then return end
		for k, v in pairs(newCfg) do
			if CONFIG[k] ~= nil then
				CONFIG[k] = v
				local ui = UI_MAP[k]
				if ui and ui.Set then pcall(function() ui:Set(v) end) end
			end
		end
		pcall(function()
			local char = lp.Character; local h = char and char:FindFirstChildOfClass("Humanoid")
			if h then
				if CONFIG.jumpPowerEnabled then h.UseJumpPower = true; h.JumpPower = CONFIG.jumpPowerValue end
				h.WalkSpeed = CONFIG.valueSpeed
			end
		end)
		if setTimerForce then pcall(function() setTimerForce(CONFIG.timerHudState == true) end) end
		if CONFIG.fullbrightEnabled then pcall(applyFullbright) end
		if CONFIG.nightSkyEnabled then pcall(applyNightSky) end
		if CONFIG.noFogEnabled then pcall(applyNoFog) end
		if CONFIG.noParticlesEnabled then pcall(hideAllParticles) else pcall(restoreAllParticles) end
		if CONFIG.noTextureEnabled then pcall(applyNoTexture) else pcall(restoreTextures) end
		if CONFIG.fpsBoosterEnabled then pcall(applyFpsBooster) else pcall(restoreFpsBooster) end
		pcall(applyLowQualityExtras)
		if CONFIG.backgroundImageEnabled then
			local img = (CONFIG.backgroundImageUrl and CONFIG.backgroundImageUrl ~= "") and CONFIG.backgroundImageUrl or BG_MAIN_IMAGE
			pcall(function() if Window and Window.SetBackgroundImage then Window:SetBackgroundImage(img) end end)
		else pcall(function() if Window and Window.SetBackgroundImage then Window:SetBackgroundImage(nil) end end) end
		pcall(function() applyHeadless(CONFIG.headlessEnabled) end)
		pcall(function() applyKorblox(CONFIG.korbloxEnabled) end)
	end
	local PROFILES = {
		Default = {},
		Farm = { farmEnabled = true, antiBotEnabled = true, spawnPartEnabled = true, playerEspEnabled = true, nextbotEspEnabled = true, timerHudState = true, fullbrightEnabled = true, noFogEnabled = true },
		["Anti Nextbot"] = { antiBotEnabled = true, nextbotEspEnabled = true, nextbotWarnNotifyEnabled = true, safeZoneEspEnabled = true, spawnPartEnabled = true, timerHudState = true },
		Visual = { playerEspEnabled = true, nextbotEspEnabled = true, tracerEspEnabled = true, boxEspEnabled = true, distanceEspEnabled = true, safeZoneEspEnabled = true },
		["Max Perf"] = { fpsBoosterEnabled = true, noTextureEnabled = true, noParticlesEnabled = true, fullbrightEnabled = true, noFogEnabled = true, disableShadowsEnabled = true, disablePostFxEnabled = true, disableAtmosphereEnabled = true, disableDecalsEnabled = true, disableLightsEnabled = true, playerEspEnabled = false, nextbotEspEnabled = false },
	}
	ConfigSection:Button({ Title = "Save Config", Callback = function()
		if not (writefile and HttpService) then notify("Config", "Executor tidak mendukung writefile.", 3); return end
		if writeConfigFile() then notify("Config", "Saved to " .. CONFIG_FILE, 3) else notify("Config", "Failed.", 3) end
	end })
	ConfigSection:Button({ Title = "Load Config", Callback = function()
		if not (readfile and isfile) then notify("Config", "Executor tidak mendukung readfile.", 3); return end
		if not isfile(CONFIG_FILE) then notify("Config", "config.json not found.", 3); return end
		local data = readConfigFile()
		if data then applyConfig(data); notify("Config", "Loaded.", 3) else notify("Config", "Failed.", 3) end
	end })
	ConfigSection:Button({ Title = "Reset Config", Callback = function()
		local function doReset() for k, v in pairs(DEFAULT_CONFIG) do CONFIG[k] = v end; applyConfig(DEFAULT_CONFIG); notify("Config", "Reset.", 3) end
		if CONFIG.confirmDestroy then
			confirmDialog("Reset Config", "Reset all config to default?", {
				{ Title = "Yes", Variant = "Primary", Callback = doReset },
				{ Title = "Cancel", Variant = "Tertiary", Callback = function() end },
			})
		else doReset() end
	end })
	ConfigSection:Dropdown({
		Title = "Config Profile", Values = {"Default", "Farm", "Anti Nextbot", "Visual", "Max Perf"}, Value = "Default", AllowNone = false,
		Callback = function(selected)
			if PROFILES[selected] then
				local merged = {}
				for k, v in pairs(DEFAULT_CONFIG) do merged[k] = v end
				for k, v in pairs(PROFILES[selected]) do merged[k] = v end
				applyConfig(merged); notify("Profile", "Applied: " .. selected, 3)
			end
		end,
	})
	local autoSave = false
	ConfigSection:Toggle({ Title = "Auto Save", Desc = "Save every 10s.", Value = false, Callback = function(v) autoSave = v end })
	task.spawn(function() while true do task.wait(10); if autoSave then pcall(writeConfigFile) end end end)
	ConfigSection:Toggle({ Title = "Auto Load On Execute", Desc = "Auto load config.json.", Value = false, Callback = function(v) CONFIG.autoLoadOnExecute = v end })
	ConfigSection:Button({ Title = "Export Config (Copy JSON)", Callback = function()
		local ok = pcall(function()
			local data = {}
			for k, v in pairs(CONFIG) do if type(v) == "number" or type(v) == "string" or type(v) == "boolean" then data[k] = v end end
			copyToClipboard(HttpService:JSONEncode(data))
		end)
		notify("Export", ok and "Copied." or "Failed.", 3)
	end })
	local importInput = nil
	importInput = ConfigSection:Input({ Title = "Import Config (Paste JSON)", Placeholder = "Paste JSON...", ClearTextOnFocus = false, Callback = function(value) importInput = value end })
	ConfigSection:Button({ Title = "Apply Import", Callback = function()
		if not importInput or importInput == "" then notify("Import", "Paste JSON first.", 2); return end
		local ok, data = pcall(function() return HttpService:JSONDecode(importInput) end)
		if ok and type(data) == "table" then applyConfig(data); notify("Import", "Config imported.", 3) else notify("Import", "Invalid JSON.", 3) end
	end })
	task.spawn(function()
		task.wait(1)
		if CONFIG.autoLoadOnExecute and readfile and isfile and isfile(CONFIG_FILE) then
			local data = readConfigFile()
			if data then applyConfig(data); notify("Config", "Auto-loaded.", 3) end
		end
	end)
end

-- ============================================================
-- TAB: SETTINGS
-- ============================================================
do
	local SettingsSection = SettingsTab:Section({ Title = "Interface Settings", Side = "Left", Collapsed = false })
	local themeNames = {}
	pcall(function() for name, _ in pairs(WindUI:GetThemes()) do table.insert(themeNames, name) end; table.sort(themeNames) end)
	if #themeNames == 0 then themeNames = {"WindUIPurple"} end
	SettingsSection:Dropdown({
		Title = "Theme", Desc = "Pick a UI theme.", Values = themeNames, Value = CONFIG.theme or "WindUIPurple", AllowNone = false,
		Callback = function(selected) CONFIG.theme = selected; pcall(function() WindUI:SetTheme(selected) end) end,
	})
	SettingsSection:Slider({
		Title = "Window Transparency", Desc = "0 = solid, 1 = transparent.", Value = { Min = 0, Max = 1, Default = CONFIG.windowTransparency or 0.08 },
		Callback = function(v) CONFIG.windowTransparency = v; pcall(function() if Window and Window.SetBackgroundTransparency then Window:SetBackgroundTransparency(v) end end) end,
	})
	SettingsSection:Slider({
		Title = "UI Scale", Desc = "0.7 - 1.5", Value = { Min = 0.7, Max = 1.5, Default = UI_SCALE_FACTOR },
		Callback = function(v) CONFIG.uiScale = v; pcall(function() if Window and Window.SetScale then Window:SetScale(v) end end) end,
	})
	SettingsSection:Toggle({
		Title = "Background Image", Value = CONFIG.backgroundImageEnabled ~= false,
		Callback = function(v)
			CONFIG.backgroundImageEnabled = v
			pcall(function()
				if Window and Window.SetBackgroundImage then
					if v then
						local img = (CONFIG.backgroundImageUrl and CONFIG.backgroundImageUrl ~= "") and CONFIG.backgroundImageUrl or BG_MAIN_IMAGE
						Window:SetBackgroundImage(img)
					else Window:SetBackgroundImage(nil) end
				end
			end)
		end,
	})
	SettingsSection:Input({
		Title = "Background Image URL", Desc = "Tempel rbxassetid://<ImageID>", Placeholder = "rbxassetid://138265890269057", ClearTextOnFocus = false,
		Callback = function(value)
			local v = tostring(value or ""):match("^%s*(.-)%s*$"); if v == "" then return end
			BG_MAIN_IMAGE = v; CONFIG.backgroundImageUrl = v
			pcall(function() if Window and Window.SetBackgroundImage then Window:SetBackgroundImage(v) end end)
			notify("Background", "Background diganti.", 2)
		end,
	})
	SettingsSection:Button({ Title = "Apply Background URL", Callback = function()
		if CONFIG.backgroundImageUrl and CONFIG.backgroundImageUrl ~= "" then
			BG_MAIN_IMAGE = CONFIG.backgroundImageUrl
			pcall(function() if Window and Window.SetBackgroundImage then Window:SetBackgroundImage(CONFIG.backgroundImageUrl) end end)
			notify("Background", "URL diterapkan.", 2)
		else notify("Background", "Tempel URL dulu.", 2) end
	end })
	SettingsSection:Button({ Title = "Reset Window Position", Callback = function()
		pcall(function() if Window and Window.SetPosition then Window:SetPosition(UDim2.fromOffset(100, 100)) end end); notify("Window", "Position reset.", 2)
	end })
	SettingsSection:Button({ Title = "Reload Script", Callback = function()
		local function reload()
			pcall(function()
				if readfile and isfile and isfile("AtomicHub/script.lua") then
					local src = readfile("AtomicHub/script.lua"); local fn = loadstring(src)
					if fn then fn() else notify("Reload", "Failed to compile.", 3) end
				else notify("Reload", "script.lua not found.", 4) end
			end)
		end
		if CONFIG.confirmDestroy then
			confirmDialog("Reload Script", "Reload the script?", {
				{ Title = "Yes", Variant = "Primary", Callback = reload },
				{ Title = "Cancel", Variant = "Tertiary", Callback = function() end },
			})
		else reload() end
	end })

	local SpawnCustomSec = SettingsTab:Section({ Title = "Spawn Part Customizable", Side = "Right", Collapsed = false })
	SpawnCustomSec:Input({ Title = "Spawn Part Name", Placeholder = "AutoFarmSpawn", ClearTextOnFocus = false, Callback = function(v) local s = tostring(v):match("^%s*(.-)%s*$"); if s ~= "" then CONFIG.spawnPartName = s end end })
	SpawnCustomSec:Slider({ Title = "Part Size X", Value = { Min = 10, Max = 200, Default = 65 }, Callback = function(v) CONFIG.spawnPartSize = Vector3.new(v, CONFIG.spawnPartSize.Y, CONFIG.spawnPartSize.Z) end })
	SpawnCustomSec:Slider({ Title = "Part Size Y", Value = { Min = 1, Max = 20, Default = 2 }, Callback = function(v) CONFIG.spawnPartSize = Vector3.new(CONFIG.spawnPartSize.X, v, CONFIG.spawnPartSize.Z) end })
	SpawnCustomSec:Slider({ Title = "Part Size Z", Value = { Min = 10, Max = 200, Default = 65 }, Callback = function(v) CONFIG.spawnPartSize = Vector3.new(CONFIG.spawnPartSize.X, CONFIG.spawnPartSize.Y, v) end })
	SpawnCustomSec:Colorpicker({ Title = "Spawn Part Color", Value = CONFIG.spawnPartColor, Callback = function(c) CONFIG.spawnPartColor = c end })
	SpawnCustomSec:Slider({ Title = "Spawn Part Transparency", Value = { Min = 0, Max = 1, Default = 0 }, Callback = function(v) CONFIG.spawnPartTransparency = v end })
	SpawnCustomSec:Slider({ Title = "Spawn Y Offset (tinggi langit)", Value = { Min = 100, Max = 10000, Default = 5000 }, Callback = function(v) CONFIG.spawnYOffset = v end })
	SpawnCustomSec:Slider({ Title = "Height Offset (posisi TP)", Value = { Min = 0, Max = 50, Default = 5 }, Callback = function(v) CONFIG.spawnHeightOffset = Vector3.new(0, v, 0) end })
	SpawnCustomSec:Input({ Title = "Image ID", Placeholder = "rbxassetid://78716225550425", ClearTextOnFocus = false, Callback = function(v) local s = tostring(v):match("^%s*(.-)%s*$"); if s ~= "" then CONFIG.animeImageId = s end end })
	SpawnCustomSec:Input({ Title = "Image Fallback", Placeholder = "rbxassetid://100895747289951", ClearTextOnFocus = false, Callback = function(v) local s = tostring(v):match("^%s*(.-)%s*$"); if s ~= "" then CONFIG.animeImageFallback = s end end })
	SpawnCustomSec:Toggle({ Title = "Rotate Spawn Part", Desc = "Animasi rotasi.", Value = CONFIG.spawnRotateEnabled, Callback = function(s) CONFIG.spawnRotateEnabled = s end })
	SpawnCustomSec:Slider({ Title = "Rotate Speed (deg/s)", Value = { Min = 5, Max = 180, Default = 30 }, Callback = function(v) CONFIG.spawnRotateSpeed = v end })
	SpawnCustomSec:Button({ Title = "Recreate Spawn Part", Callback = function()
		local ex = WS:FindFirstChild(CONFIG.spawnPartName)
		if ex then pcall(function() ex:Destroy() end) end
		spawnPart, spawnCFrame, spawnY = nil, nil, nil
		if CONFIG.spawnPartEnabled then pcall(createSpawnPart); task.wait(0.2); pcall(tpToSpawn); notify("Spawn Part", "Recreated.", 2)
		else notify("Spawn Part", "Aktifkan Spawn Part dulu.", 2) end
	end })

	local ConfirmSec = SettingsTab:Section({ Title = "Confirm Dialogs", Side = "Left", Collapsed = false })
	ConfirmSec:Toggle({ Title = "Confirm Before Rejoin", Value = CONFIG.confirmRejoin ~= false, Callback = function(v) CONFIG.confirmRejoin = v end })
	ConfirmSec:Toggle({ Title = "Confirm Before Destroy", Value = CONFIG.confirmDestroy ~= false, Callback = function(v) CONFIG.confirmDestroy = v end })

	local SysSec = SettingsTab:Section({ Title = "System", Side = "Left", Collapsed = false })
	SysSec:Toggle({ Title = "Auto Rejoin On Kick", Desc = "Auto rejoin if character dies / kicked.", Value = CONFIG.autoRejoinOnKick == true, Callback = function(v) CONFIG.autoRejoinOnKick = v end })
	task.spawn(function()
		while true do
			task.wait(5)
			if CONFIG.autoRejoinOnKick and lp.Parent == Players then
				if not lp.Character or not lp.Character.Parent then
					pcall(function() TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, lp) end); break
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
	if not lp.Character then pcall(applyNightSky); pcall(applyFullbright); pcall(applyNoFog) end
end, 5)

print("[Atomic Hub + Evade v20.1] Loaded! Auto Revive TP to Downed ANTI-GAGAL, Custom Body Parts, Timer HUD, Spawn Part Y=5000, UI Scale adaptive " .. UI_SCALE_FACTOR .. ".")
