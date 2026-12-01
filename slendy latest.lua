
if not game:IsLoaded() then
	game.Loaded:Wait()
end


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

-- VirtualInputManager is not exposed consistently by every client/executor.
-- Keep the UI loadable when it is unavailable; input-driven features check it at use time.
local VirtualInputManager = nil
pcall(function()
	VirtualInputManager = game:GetService("VirtualInputManager")
end)

function __PR_sendVirtualKeyEvent(isDown, keyCode)
	if not VirtualInputManager then return false end
	local ok = pcall(function()
		VirtualInputManager:SendKeyEvent(isDown, keyCode, false, game)
	end)
	return ok
end

function __PR_sendVirtualMouseButtonEvent(x, y, button, isDown)
	if not VirtualInputManager then return false end
	local ok = pcall(function()
		VirtualInputManager:SendMouseButtonEvent(x, y, button, isDown, game, 1)
	end)
	return ok
end

local localPlayer = Players.LocalPlayer
while not localPlayer do
	task.wait(0.1)
	localPlayer = Players.LocalPlayer
end

-- PlayerGui must exist before any ScreenGui is created.
-- Do not use a timeout here: a nil PlayerGui causes the menu to be parented nowhere.
local playerGui = localPlayer:WaitForChild("PlayerGui")

local SCRIPT_TITLE = "Project REDEMPTION"
local LOGO_ASSET_ID = "rbxassetid://102475726541959"
local FOOTER_CREDIT = "this script was made purely by trtu"
local EXEC_WARNING_TEXT = "you will be kicked by anticheat rejoin for it to work"

function __PR_getExecGlobal(name)
	-- Executor globals may live in getgenv(), getfenv(), or the shared environment.
	local candidates = {}
	pcall(function()
		local getgenvFunction = rawget(_G, "getgenv")
		if type(getgenvFunction) == "function" then
			table.insert(candidates, getgenvFunction())
		end
	end)
	pcall(function()
		if type(_G) == "table" then
			table.insert(candidates, _G)
		end
	end)
	pcall(function()
		if type(shared) == "table" then
			table.insert(candidates, shared)
		end
	end)
	for _, env in ipairs(candidates) do
		if type(env) == "table" then
			local value = rawget(env, name)
			if value ~= nil then
				return value
			end
		end
	end
	return nil
end

local CHARACTER_LIST = {
	"Tank",
	"Announcer",
	"Po",
	"Tinkywinky",
	"Chainsaw",
	"Jaws",
	"LaaLaa",
	"Skintubby",
	"SkintubbyRun",
	"Crawler",
	"Shadow",
	"Cave",
	"Yeti",
	"Arrow",
	"Dollface",
	"Overseer",
	"Ranger",
}

local MODES = { "ALWAYS", "KEY", "OFF" }

function __PR_makeFeature(label, defaultModeIndex, defaultKey)
	return {
		label = label,
		modeIndex = defaultModeIndex,
		keyCode = defaultKey,
		keyActive = false,
		listeningKey = false,
	}
end

local features = {
	fovCircle = __PR_makeFeature("FOV Circle", 1, Enum.KeyCode.F1),
	leadMarker = __PR_makeFeature("Lead Marker", 1, Enum.KeyCode.F2),
	pingLead = __PR_makeFeature("Ping Lead", 1, Enum.KeyCode.F3),
	silentAim = __PR_makeFeature("Silent Aim", 1, Enum.KeyCode.F4),
	hitbox = __PR_makeFeature("Look Hitbox", 1, Enum.KeyCode.H),
	flashShield = __PR_makeFeature("Flash Shield", 1, Enum.KeyCode.G),
	stunsCounter = __PR_makeFeature("Stuns Counter", 1, Enum.KeyCode.F6),
	threatRadar = __PR_makeFeature("Monster Radar", 1, Enum.KeyCode.F7),
	jesusWalk = __PR_makeFeature("Jesus Walk", 1, Enum.KeyCode.J),
	dodge = __PR_makeFeature("Player Dodge", 1, Enum.KeyCode.C),
	autoCustard = __PR_makeFeature("Auto Custard", 2, Enum.KeyCode.N),
	autoTarget = __PR_makeFeature("Auto Target", 2, Enum.KeyCode.Z),
	aimbot = __PR_makeFeature("Ability Aimbot", 2, Enum.KeyCode.X),
	esp = __PR_makeFeature("ESP", 1, Enum.KeyCode.V),
	autoRumble = __PR_makeFeature("Auto Rumble", 2, Enum.KeyCode.R),
	autoDoors = __PR_makeFeature("Auto Doors", 2, Enum.KeyCode.B),
}

local config = {
	espTargetMode = 1,
	espPlayers = true,
	espMonsters = true,
	oppositeTeamOnly = false,
	wallCheck = false,
	fovRadiusPx = 160,
	aimbotFovPx = 130,
	aimbotFallbackWholeScreen = true,
	aimbotPredictMovement = true,
	aimbotLeadFactor = 0.085,
	closeRangeGuardDist = 2.6,
	maxRange = 300,
	hookSpeed = 240,
	hookKey = Enum.KeyCode.E,
	secondaryAbilityKey = Enum.KeyCode.F,
	silentAimBoostDuration = 0.5,
	moveSpeedThreshold = 1.5,
	maxLeadTime = 0.7,
	maxLeadDistance = 55,
	pingMultiplier = 1.0,
	maxPingSec = 0.25,
	leadScale = 1.0,
	flashMaxRange = 50,
	stunWindowSec = 1.25,
	hitboxSize = 11.5,
	hitboxTransparency = 0.55,
	doorRadius = 11,
	doorCooldown = 0.65,
	autoTargetSpeed = 25.5,
	autoAttackDist = 9.5,
	autoKnockdownDist = 12.0,
	autoSecondaryDist = 8.0,
	autoAttackCooldown = 0.18,
	autoAbilityCooldown = 1.25,
	autoSecondaryCooldown = 2.2,
	custardAvoidRadius = 11.0,
	custardPickupDist = 250.0,
	dodgeThreatRadius = 48.0,
	dodgePanicRadius = 18.0,
	dodgeJukeHorizon = 0.65,
	lidarRange = 18.0,
	lidarRayCount = 16,
	lidarShowLasers = false,
	abilitySpeedDuration = 2.6,
	abilityMinBoostSpeed = 28.0,
	rumbleEdgeSearchDist = 45.0,
	rumbleEdgeJumpMargin = 1.65,
	rumbleFlickDelay = 0.06,
	minimizeKey = Enum.KeyCode.LeftControl,
	shutdownKey = Enum.KeyCode.RightControl,
	charIndex = 1,
}

local isTouchDevice = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local destroyed = false
local minimized = false
local cursorUnlocked = false
local trackers = {}
local connections = {}
local activeKeybindRef = nil
local featureRefreshers = {}

local lockedAimbotTarget = nil
local aimbotHighlight = nil
local autoTargetModel = nil
local autoTargetHighlight = nil
local lastAutoAttackClock = 0
local lastAutoAbilityClock = 0
local lastAutoSecondaryClock = 0
local lastAutoJumpClock = 0
local lastLidarScanClock = 0
local lastLaserDrawClock = 0
local lastSteerBiasSign = 1
local lastJukeFlipClock = 0
local currentJukeSign = 1
local activeAutoMoveDir = nil

-- Forward declarations for functions referenced before their definitions.
local isAbilitySpeedActive
local isMovementOrAttackTrack
local isExplicitStunOrKnockdownTrack
local stopAutoRumbleCleanly

local heldMoveKeys = {
	[Enum.KeyCode.W] = false,
	[Enum.KeyCode.A] = false,
	[Enum.KeyCode.S] = false,
	[Enum.KeyCode.D] = false,
	[Enum.KeyCode.LeftShift] = false,
}

local latestLidarHits = {}
local lidarLaserFolder = nil
local pooledLaserParts = {}
local wholeMapSnapshot = nil

local jesusPlatform = nil
local suppressedTouchParts = {}

local silentAimUntil = 0
local silentAimTargetModel = nil
local latestExactPredPos = nil
local latestSilentAimTarget = nil

local modifiedRoots = {}

local SHIELD_PART_SIZE = Vector3.new(8, 6.7, 0.3)
local pooledShieldPart = nil
local pooledShieldLight = nil
local pooledShieldEmbers = nil
local pooledShieldGroups = {}
local pooledShieldHexLines = {}
local pooledShieldFlickerCores = {}
local shieldActive = false
local shieldStartTime = 0
local shieldDirLocal = Vector3.new(0, 0, -1)
local shieldFadeToken = 0

local baseWalkSpeed = 16
local sprintSpeedBoost = 8
local abilitySpeedActiveUntil = 0
local abilityObservedMaxSpeed = 0
local autoRumblePhase = "IDLE"
local autoRumbleTargetEdge = nil
local autoRumbleSideSign = 1
local autoRumbleLastStateClock = 0
local autoRumbleConn = nil
local wasInStunWindow = false
local blockedStunAnimIds = {}
local _savedWalkAnimTrack = nil
local stunActiveUntil = 0
local lastStunBlockCountClock = 0
local stunsBlockedCount = 0
local lastStunScanClock = 0
local _lastAnimRepairClock = 0
local lastEspScanClock = 0
local lastDoorScanClock = 0
local hiddenFlashGuis = {}
local cachedSounds = {}
local cachedAnimator = nil
local wrappedRemoteConnections = {}

local cachedDoorParts = {}
local cachedLiquidPools = {}
local cachedCustardPickups = {}
local cachedMonsters = {}
local lastWorldCacheRefresh = 0
local lastDoorTrigger = 0

local espObjects = {}

local raycastParams = RaycastParams.new()
raycastParams.FilterType = Enum.RaycastFilterType.Exclude
raycastParams.IgnoreWater = true

-- Determine if local player is currently playing as a monster/tubby rather than a survivor player
function __PR_isLocalPlayerPlayingAsMonster()
	local char = localPlayer.Character
	if not char then
		return false
	end
	local cname = char.Name:lower()
	for _, mname in ipairs(CHARACTER_LIST) do
		if cname == mname:lower() or cname:find(mname:lower()) then
			return true
		end
	end
	if char:GetAttribute("IsMonster") == true or char:GetAttribute("Monster") == true then
		return true
	end
	local team = localPlayer.Team
	if team and (team.Name:lower():find("monster") or team.Name:lower():find("tubby") or team.Name:lower():find("infected")) then
		return true
	end
	return false
end

function __PR_isFeatureActive(name)
	local f = features[name]
	if not f then
		return false
	end
	local mode = MODES[f.modeIndex]
	if mode == "ALWAYS" then
		return true
	elseif mode == "KEY" then
		return f.keyActive
	end
	return false
end

function __PR_refreshAllFeatureButtons()
	for _, refreshFn in pairs(featureRefreshers) do
		refreshFn()
	end
end

-- ScreenGui Root (prefer gethui / CoreGui when available so game UIs or resets never hide it)
local screenGui = Instance.new("ScreenGui")
screenGui.Name = "ProjectRedemptionGui"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true
screenGui.DisplayOrder = 999999
screenGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

function __PR_attachGuiToSafeContainer(gui)
	-- PlayerGui is the supported on-screen container for a player's ScreenGui.
	-- Parenting directly here avoids executor-specific gethui/CoreGui failures.
	local ok, err = pcall(function()
		gui.Parent = playerGui
	end)

	if not ok or gui.Parent ~= playerGui then
		warn("[Project REDEMPTION] GUI attachment failed: " .. tostring(err))
		return false
	end

	gui.Enabled = true
	gui.DisplayOrder = 999999
	gui.IgnoreGuiInset = true
	return true
end

local guiAttached = __PR_attachGuiToSafeContainer(screenGui)
if not guiAttached then
	warn("[Project REDEMPTION] Menu could not be attached to PlayerGui.")
end

-- Right Middle-Down Feature Toast Warning Box with OK Button
local toastBox = Instance.new("Frame")
toastBox.Name = "FeatureWarningToast"
toastBox.AnchorPoint = Vector2.new(1, 0.72)
toastBox.Position = UDim2.new(1, -18, 0.72, 0)
toastBox.Size = UDim2.fromOffset(276, 68)
toastBox.BackgroundColor3 = Color3.fromRGB(22, 22, 30)
toastBox.BackgroundTransparency = 0.08
toastBox.BorderSizePixel = 0
toastBox.Visible = false
toastBox.ZIndex = 90
toastBox.Parent = screenGui

local toastCorner = Instance.new("UICorner")
toastCorner.CornerRadius = UDim.new(0, 8)
toastCorner.Parent = toastBox

local toastStroke = Instance.new("UIStroke")
toastStroke.Thickness = 1.5
toastStroke.Color = Color3.fromRGB(255, 180, 50)
toastStroke.Parent = toastBox

local toastLabel = Instance.new("TextLabel")
toastLabel.Name = "ToastText"
toastLabel.Position = UDim2.fromOffset(10, 6)
toastLabel.Size = UDim2.new(1, -20, 0, 28)
toastLabel.BackgroundTransparency = 1
toastLabel.Font = Enum.Font.GothamBold
toastLabel.TextSize = 12
toastLabel.TextWrapped = true
toastLabel.TextColor3 = Color3.fromRGB(255, 235, 160)
toastLabel.Text = ""
toastLabel.ZIndex = 91
toastLabel.Parent = toastBox

local toastOkBtn = Instance.new("TextButton")
toastOkBtn.Name = "ToastOkButton"
toastOkBtn.AnchorPoint = Vector2.new(0.5, 1)
toastOkBtn.Position = UDim2.new(0.5, 0, 1, -6)
toastOkBtn.Size = UDim2.fromOffset(72, 22)
toastOkBtn.BackgroundColor3 = Color3.fromRGB(52, 118, 82)
toastOkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
toastOkBtn.Font = Enum.Font.GothamBold
toastOkBtn.TextSize = 11
toastOkBtn.Text = "OK"
toastOkBtn.BorderSizePixel = 0
toastOkBtn.ZIndex = 92
toastOkBtn.Parent = toastBox

local toastOkCorner = Instance.new("UICorner")
toastOkCorner.CornerRadius = UDim.new(0, 5)
toastOkCorner.Parent = toastOkBtn

local toastCounter = 0
function __PR_showFeatureWarning(featureName, enabled)
	if destroyed then
		return
	end
	toastCounter = toastCounter + 1
	local myToastId = toastCounter
	local stateWord = enabled and "enabled" or "disabled"
	toastLabel.Text = string.format("Feature %s %s", featureName, stateWord)
	toastStroke.Color = (enabled and { (Color3.fromRGB(80, 230, 140)) } or { (Color3.fromRGB(255, 120, 80)) })[1]
	toastBox.Visible = true

	task.delay(4.0, function()
		if not destroyed and toastCounter == myToastId then
			toastBox.Visible = false
		end
	end)
end

toastOkBtn.MouseButton1Click:Connect(function()
	toastCounter = toastCounter + 1
	toastBox.Visible = false
end)

-- Immediate Execution Warning Modal with OK Button
local execModal = Instance.new("Frame")
execModal.Name = "ExecutionWarningModal"
execModal.AnchorPoint = Vector2.new(0.5, 0.5)
execModal.Position = UDim2.fromScale(0.5, 0.5)
execModal.Size = UDim2.fromOffset(360, 122)
execModal.BackgroundColor3 = Color3.fromRGB(16, 16, 22)
execModal.BackgroundTransparency = 0.04
execModal.BorderSizePixel = 0
execModal.Visible = true
execModal.ZIndex = 120
execModal.Parent = screenGui

local execCorner = Instance.new("UICorner")
execCorner.CornerRadius = UDim.new(0, 10)
execCorner.Parent = execModal

local execStroke = Instance.new("UIStroke")
execStroke.Thickness = 2
execStroke.Color = Color3.fromRGB(255, 85, 70)
execStroke.Parent = execModal

local execTitle = Instance.new("TextLabel")
execTitle.Position = UDim2.fromOffset(12, 8)
execTitle.Size = UDim2.new(1, -24, 0, 18)
execTitle.BackgroundTransparency = 1
execTitle.Font = Enum.Font.GothamBold
execTitle.TextSize = 12
execTitle.TextColor3 = Color3.fromRGB(255, 110, 95)
execTitle.Text = SCRIPT_TITLE .. " - WARNING"
execTitle.ZIndex = 121
execTitle.Parent = execModal

local execMsg = Instance.new("TextLabel")
execMsg.Position = UDim2.fromOffset(14, 28)
execMsg.Size = UDim2.new(1, -28, 0, 44)
execMsg.BackgroundTransparency = 1
execMsg.Font = Enum.Font.GothamBold
execMsg.TextSize = 13
execMsg.TextWrapped = true
execMsg.TextColor3 = Color3.fromRGB(255, 255, 255)
execMsg.Text = EXEC_WARNING_TEXT
execMsg.ZIndex = 121
execMsg.Parent = execModal

local execOkBtn = Instance.new("TextButton")
execOkBtn.Name = "ExecWarningOkButton"
execOkBtn.AnchorPoint = Vector2.new(0.5, 1)
execOkBtn.Position = UDim2.new(0.5, 0, 1, -12)
execOkBtn.Size = UDim2.fromOffset(96, 28)
execOkBtn.BackgroundColor3 = Color3.fromRGB(48, 125, 86)
execOkBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
execOkBtn.Font = Enum.Font.GothamBold
execOkBtn.TextSize = 12
execOkBtn.Text = "OK"
execOkBtn.BorderSizePixel = 0
execOkBtn.ZIndex = 122
execOkBtn.Parent = execModal

local execOkCorner = Instance.new("UICorner")
execOkCorner.CornerRadius = UDim.new(0, 6)
execOkCorner.Parent = execOkBtn

execOkBtn.MouseButton1Click:Connect(function()
	execModal.Visible = false
end)

-- Top-Right Monster & Player Radar HUD
local radarFrame = Instance.new("Frame")
radarFrame.Name = "ThreatRadarHud"
radarFrame.AnchorPoint = Vector2.new(1, 0)
radarFrame.Position = UDim2.new(1, -16, 0, 14)
radarFrame.Size = UDim2.fromOffset(290, 32)
radarFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
radarFrame.BackgroundTransparency = 0.15
radarFrame.BorderSizePixel = 0
radarFrame.Visible = true
radarFrame.Parent = screenGui

local radarCorner = Instance.new("UICorner")
radarCorner.CornerRadius = UDim.new(0, 8)
radarCorner.Parent = radarFrame

local radarStroke = Instance.new("UIStroke")
radarStroke.Thickness = 1.5
radarStroke.Color = Color3.fromRGB(80, 220, 255)
radarStroke.Parent = radarFrame

local radarLabel = Instance.new("TextLabel")
radarLabel.Name = "RadarText"
radarLabel.Size = UDim2.fromScale(1, 1)
radarLabel.BackgroundTransparency = 1
radarLabel.Font = Enum.Font.GothamBold
radarLabel.TextSize = 11
radarLabel.TextColor3 = Color3.fromRGB(180, 240, 255)
radarLabel.Text = "RADAR: SCANNING"
radarLabel.Parent = radarFrame

-- Bottom-Center Stuns Blocked Counter HUD
local stunsCounterFrame = Instance.new("Frame")
stunsCounterFrame.Name = "StunsBlockedCounterHud"
stunsCounterFrame.AnchorPoint = Vector2.new(0.5, 1)
stunsCounterFrame.Position = UDim2.new(0.5, 0, 1, -16)
stunsCounterFrame.Size = UDim2.fromOffset(210, 30)
stunsCounterFrame.BackgroundColor3 = Color3.fromRGB(18, 18, 24)
stunsCounterFrame.BackgroundTransparency = 0.15
stunsCounterFrame.BorderSizePixel = 0
stunsCounterFrame.Visible = true
stunsCounterFrame.Parent = screenGui

local stunsCorner = Instance.new("UICorner")
stunsCorner.CornerRadius = UDim.new(0, 8)
stunsCorner.Parent = stunsCounterFrame

local stunsStroke = Instance.new("UIStroke")
stunsStroke.Thickness = 1.5
stunsStroke.Color = Color3.fromRGB(255, 145, 45)
stunsStroke.Parent = stunsCounterFrame

local stunsCounterLabel = Instance.new("TextLabel")
stunsCounterLabel.Name = "CounterText"
stunsCounterLabel.Size = UDim2.fromScale(1, 1)
stunsCounterLabel.BackgroundTransparency = 1
stunsCounterLabel.Font = Enum.Font.GothamBold
stunsCounterLabel.TextSize = 12
stunsCounterLabel.TextColor3 = Color3.fromRGB(255, 210, 110)
stunsCounterLabel.Text = "STUNS BLOCKED: 0"
stunsCounterLabel.Parent = stunsCounterFrame

function __PR_refreshStunsCounterHud()
	stunsCounterFrame.Visible = __PR_isFeatureActive("stunsCounter")
	stunsCounterLabel.Text = string.format("STUNS BLOCKED: %d", stunsBlockedCount)
	radarFrame.Visible = __PR_isFeatureActive("threatRadar")
end

-- FOV Circle
local fovCircle = Instance.new("Frame")
fovCircle.Name = "FovCircle"
fovCircle.AnchorPoint = Vector2.new(0.5, 0.5)
fovCircle.Position = UDim2.fromScale(0.5, 0.5)
fovCircle.Size = UDim2.fromOffset(config.fovRadiusPx * 2, config.fovRadiusPx * 2)
fovCircle.BackgroundTransparency = 1
fovCircle.Visible = false
fovCircle.Parent = screenGui

local circleCorner = Instance.new("UICorner")
circleCorner.CornerRadius = UDim.new(1, 0)
circleCorner.Parent = fovCircle

local circleStroke = Instance.new("UIStroke")
circleStroke.Thickness = 2
circleStroke.Color = Color3.fromRGB(255, 255, 255)
circleStroke.Transparency = 0.25
circleStroke.Parent = fovCircle

-- Locked target marker (green ring)
local lockMarker = Instance.new("Frame")
lockMarker.Name = "LockMarker"
lockMarker.AnchorPoint = Vector2.new(0.5, 0.5)
lockMarker.Size = UDim2.fromOffset(18, 18)
lockMarker.BackgroundTransparency = 1
lockMarker.Visible = false
lockMarker.Parent = screenGui

local lockCorner = Instance.new("UICorner")
lockCorner.CornerRadius = UDim.new(1, 0)
lockCorner.Parent = lockMarker

local lockStroke = Instance.new("UIStroke")
lockStroke.Thickness = 2
lockStroke.Color = Color3.fromRGB(80, 255, 130)
lockStroke.Parent = lockMarker

-- Predicted lead marker (orange ring)
local predMarker = Instance.new("Frame")
predMarker.Name = "PredMarker"
predMarker.AnchorPoint = Vector2.new(0.5, 0.5)
predMarker.Size = UDim2.fromOffset(16, 16)
predMarker.BackgroundTransparency = 1
predMarker.Visible = false
predMarker.Parent = screenGui

local predCorner = Instance.new("UICorner")
predCorner.CornerRadius = UDim.new(1, 0)
predCorner.Parent = predMarker

local predStroke = Instance.new("UIStroke")
predStroke.Thickness = 2.5
predStroke.Color = Color3.fromRGB(255, 145, 25)
predStroke.Parent = predMarker

-- Top-center toggle button (PC & Mobile) with Decal Logo on left + Purple Clean Theme
local miniBox = Instance.new("TextButton")
miniBox.Name = "MiniBox"
miniBox.AnchorPoint = Vector2.new(0.5, 0)
miniBox.Position = UDim2.new(0.5, 0, 0, 12)
miniBox.Size = UDim2.fromOffset(268, 34)
miniBox.BackgroundColor3 = Color3.fromRGB(30, 18, 48)
miniBox.TextColor3 = Color3.fromRGB(242, 232, 255)
miniBox.Font = Enum.Font.GothamBold
miniBox.TextSize = 11
miniBox.Text = (isTouchDevice and { ("     " .. SCRIPT_TITLE .. " [TAP]") } or { ("     " .. SCRIPT_TITLE .. " [LCtrl]") })[1]
miniBox.BorderSizePixel = 0
miniBox.Visible = true
miniBox.Parent = screenGui

local miniLogo = Instance.new("ImageLabel")
miniLogo.Name = "BrandLogo"
miniLogo.AnchorPoint = Vector2.new(0, 0.5)
miniLogo.Position = UDim2.new(0, 8, 0.5, 0)
miniLogo.Size = UDim2.fromOffset(22, 22)
miniLogo.BackgroundTransparency = 1
miniLogo.Image = LOGO_ASSET_ID
miniLogo.ScaleType = Enum.ScaleType.Fit
miniLogo.Parent = miniBox

local miniCorner = Instance.new("UICorner")
miniCorner.CornerRadius = UDim.new(0, 8)
miniCorner.Parent = miniBox

local miniStroke = Instance.new("UIStroke")
miniStroke.Thickness = 1.5
miniStroke.Color = Color3.fromRGB(168, 105, 255)
miniStroke.Transparency = 0.15
miniStroke.Parent = miniBox

-- Mobile / Touch Quick Buttons
local mobilePad = Instance.new("Frame")
mobilePad.Name = "MobileQuickPad"
mobilePad.AnchorPoint = Vector2.new(1, 0.5)
mobilePad.Position = UDim2.new(1, -12, 0.42, 0)
mobilePad.Size = UDim2.fromOffset(102, 224)
mobilePad.BackgroundTransparency = 1
mobilePad.Visible = isTouchDevice
mobilePad.Parent = screenGui

local mobileLayout = Instance.new("UIListLayout")
mobileLayout.Padding = UDim.new(0, 6)
mobileLayout.Parent = mobilePad

function __PR_makeMobileQuickBtn(text, bg, onClick)
	local b = Instance.new("TextButton")
	b.Size = UDim2.new(1, 0, 0, 32)
	b.BackgroundColor3 = bg
	b.BackgroundTransparency = 0.18
	b.TextColor3 = Color3.fromRGB(255, 255, 255)
	b.Font = Enum.Font.GothamBold
	b.TextSize = 10
	b.Text = text
	b.BorderSizePixel = 0
	b.Parent = mobilePad

	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 7)
	c.Parent = b

	b.MouseButton1Click:Connect(function()
		if not destroyed then
			onClick()
		end
	end)
	return b
end

-- Config Panel
local vpNow = (workspace.CurrentCamera and { workspace.CurrentCamera.ViewportSize } or { (Vector2.new(1280, 720)) })[1]
local panelW = math.clamp(vpNow.X - 32, 265, 330)
local panelH = math.clamp(vpNow.Y - 96, 260, 580)

local panel = Instance.new("ScrollingFrame")
panel.Name = "ConfigPanel"
panel.Size = UDim2.fromOffset(panelW, panelH)
panel.Position = UDim2.fromOffset(16, 56)
panel.BackgroundColor3 = Color3.fromRGB(24, 15, 38)
panel.BackgroundTransparency = 0.04
panel.BorderSizePixel = 0
panel.Active = true
panel.ScrollBarThickness = 5
panel.ScrollBarImageColor3 = Color3.fromRGB(168, 105, 255)
panel.CanvasSize = UDim2.fromOffset(0, 940)
panel.Visible = true
panel.Parent = screenGui

local panelCorner = Instance.new("UICorner")
panelCorner.CornerRadius = UDim.new(0, 10)
panelCorner.Parent = panel

local panelStroke = Instance.new("UIStroke")
panelStroke.Thickness = 1.5
panelStroke.Color = Color3.fromRGB(152, 92, 245)
panelStroke.Parent = panel

local panelPadding = Instance.new("UIPadding")
panelPadding.PaddingTop = UDim.new(0, 8)
panelPadding.PaddingBottom = UDim.new(0, 10)
panelPadding.PaddingLeft = UDim.new(0, 8)
panelPadding.PaddingRight = UDim.new(0, 10)
panelPadding.Parent = panel

local listLayout = Instance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 4)
listLayout.Parent = panel

listLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	panel.CanvasSize = UDim2.fromOffset(0, listLayout.AbsoluteContentSize.Y + 26)
end)

local orderCounter = 0
function __PR_nextOrder()
	orderCounter = orderCounter + 1
	return orderCounter
end

local headerRow = Instance.new("Frame")
headerRow.Name = "HeaderRow"
headerRow.LayoutOrder = __PR_nextOrder()
headerRow.Size = UDim2.new(1, 0, 0, 26)
headerRow.BackgroundColor3 = Color3.fromRGB(36, 22, 58)
headerRow.BorderSizePixel = 0
headerRow.Parent = panel

local headerCorner = Instance.new("UICorner")
headerCorner.CornerRadius = UDim.new(0, 6)
headerCorner.Parent = headerRow

local headerLogo = Instance.new("ImageLabel")
headerLogo.Name = "HeaderLogo"
headerLogo.AnchorPoint = Vector2.new(0, 0.5)
headerLogo.Position = UDim2.new(0, 6, 0.5, 0)
headerLogo.Size = UDim2.fromOffset(20, 20)
headerLogo.BackgroundTransparency = 1
headerLogo.Image = LOGO_ASSET_ID
headerLogo.ScaleType = Enum.ScaleType.Fit
headerLogo.Parent = headerRow

local titleLabel = Instance.new("TextLabel")
titleLabel.Name = "Title"
titleLabel.Position = UDim2.fromOffset(30, 0)
titleLabel.Size = UDim2.new(1, -34, 1, 0)
titleLabel.BackgroundTransparency = 1
titleLabel.Text = SCRIPT_TITLE .. " • LCtrl Hide • RCtrl Exit"
titleLabel.TextColor3 = Color3.fromRGB(240, 226, 255)
titleLabel.TextXAlignment = Enum.TextXAlignment.Left
titleLabel.Font = Enum.Font.GothamBold
titleLabel.TextSize = 11
titleLabel.Parent = headerRow

function __PR_formatFeatureText(label, f)
	local mode = MODES[f.modeIndex]
	if f.listeningKey then
		return string.format("%s: [Press Key...]", label)
	elseif mode == "KEY" then
		return string.format("%s: KEY [%s] (%s)", label, f.keyCode.Name, f.keyActive and "ON" or "OFF")
	end
	return string.format("%s: %s", label, mode)
end

function __PR_styleFeatureButton(modeBtn, bindBtn, label, f)
	local mode = MODES[f.modeIndex]
	modeBtn.Text = __PR_formatFeatureText(label, f)
	bindBtn.Text = f.keyCode.Name
	if f.listeningKey then
		modeBtn.BackgroundColor3 = Color3.fromRGB(155, 100, 38)
	elseif mode == "ALWAYS" or (mode == "KEY" and f.keyActive) then
		modeBtn.BackgroundColor3 = Color3.fromRGB(114, 58, 198)
	elseif mode == "KEY" then
		modeBtn.BackgroundColor3 = Color3.fromRGB(64, 42, 105)
	else
		modeBtn.BackgroundColor3 = Color3.fromRGB(42, 30, 62)
	end
end

function __PR_applyFeatureSideEffects(featureKey)
	if featureKey == "aimbot" and not __PR_isFeatureActive("aimbot") then
		lockedAimbotTarget = nil
		if aimbotHighlight then
			aimbotHighlight.Adornee = nil
			aimbotHighlight.Enabled = false
		end
	elseif featureKey == "autoTarget" and not __PR_isFeatureActive("autoTarget") then
		autoTargetModel = nil
	elseif featureKey == "stunsCounter" or featureKey == "threatRadar" then
		__PR_refreshStunsCounterHud()
	end
end

function __PR_makeThreeModeFeature(label, featureKey)
	local f = features[featureKey]
	local row = Instance.new("Frame")
	row.Name = "Feature_" .. featureKey
	row.LayoutOrder = __PR_nextOrder()
	row.Size = UDim2.new(1, 0, 0, 26)
	row.BackgroundTransparency = 1
	row.Parent = panel

	local modeBtn = Instance.new("TextButton")
	modeBtn.Size = UDim2.new(1, -62, 1, 0)
	modeBtn.Position = UDim2.fromOffset(0, 0)
	modeBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	modeBtn.Font = Enum.Font.GothamMedium
	modeBtn.TextSize = 11
	modeBtn.BorderSizePixel = 0
	modeBtn.Parent = row

	local modeCorner = Instance.new("UICorner")
	modeCorner.CornerRadius = UDim.new(0, 5)
	modeCorner.Parent = modeBtn

	local bindBtn = Instance.new("TextButton")
	bindBtn.Size = UDim2.fromOffset(58, 26)
	bindBtn.Position = UDim2.new(1, -58, 0, 0)
	bindBtn.BackgroundColor3 = Color3.fromRGB(62, 62, 74)
	bindBtn.TextColor3 = Color3.fromRGB(230, 230, 240)
	bindBtn.Font = Enum.Font.GothamBold
	bindBtn.TextSize = 10
	bindBtn.Text = f.keyCode.Name
	bindBtn.BorderSizePixel = 0
	bindBtn.Parent = row

	local bindCorner = Instance.new("UICorner")
	bindCorner.CornerRadius = UDim.new(0, 5)
	bindCorner.Parent = bindBtn

	local function refreshThisFeature()
		__PR_styleFeatureButton(modeBtn, bindBtn, label, f)
	end
	featureRefreshers[featureKey] = refreshThisFeature
	refreshThisFeature()

	modeBtn.MouseButton1Click:Connect(function()
		if destroyed then
			return
		end
		local wasActive = __PR_isFeatureActive(featureKey)
		f.listeningKey = false
		if activeKeybindRef and activeKeybindRef.feature == f then
			activeKeybindRef = nil
		end
		f.modeIndex = (f.modeIndex % #MODES) + 1
		if MODES[f.modeIndex] == "KEY" then
			f.keyActive = true
		else
			f.keyActive = false
		end
		__PR_applyFeatureSideEffects(featureKey)
		refreshThisFeature()
		local nowActive = __PR_isFeatureActive(featureKey)
		if nowActive ~= wasActive then
			__PR_showFeatureWarning(label, nowActive)
		end
	end)

	bindBtn.MouseButton1Click:Connect(function()
		if destroyed then
			return
		end
		local wasActive = __PR_isFeatureActive(featureKey)
		if activeKeybindRef then
			activeKeybindRef.feature.listeningKey = false
			__PR_styleFeatureButton(activeKeybindRef.modeBtn, activeKeybindRef.bindBtn, activeKeybindRef.label, activeKeybindRef.feature)
		end
		f.listeningKey = true
		f.modeIndex = 2
		f.keyActive = true
		activeKeybindRef = { feature = f, modeBtn = modeBtn, bindBtn = bindBtn, label = label }
		__PR_applyFeatureSideEffects(featureKey)
		refreshThisFeature()
		if not wasActive then
			__PR_showFeatureWarning(label, true)
		end
	end)
end

function __PR_makeSimpleToggle(labelText, initial, onChanged)
	local btn = Instance.new("TextButton")
	btn.LayoutOrder = __PR_nextOrder()
	btn.Size = UDim2.new(1, 0, 0, 24)
	btn.TextColor3 = Color3.fromRGB(255, 255, 255)
	btn.Font = Enum.Font.GothamMedium
	btn.TextSize = 11
	btn.BorderSizePixel = 0
	btn.Parent = panel

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 5)
	corner.Parent = btn

	local state = initial
	local function refresh()
		btn.BackgroundColor3 = (state and { (Color3.fromRGB(114, 58, 198)) } or { (Color3.fromRGB(42, 30, 62)) })[1]
		btn.Text = string.format("%s: %s", labelText, state and "ON" or "OFF")
	end
	refresh()

	btn.MouseButton1Click:Connect(function()
		if destroyed then
			return
		end
		state = not state
		refresh()
		onChanged(state)
		__PR_showFeatureWarning(labelText, state)
	end)
end

function __PR_makeStepper(
	labelText,
	step,
	minVal,
	maxVal,
	getVal,
	setVal
)
	local row = Instance.new("Frame")
	row.LayoutOrder = __PR_nextOrder()
	row.Size = UDim2.new(1, 0, 0, 24)
	row.BackgroundTransparency = 1
	row.Parent = panel

	local minusBtn = Instance.new("TextButton")
	minusBtn.Size = UDim2.fromOffset(28, 24)
	minusBtn.BackgroundColor3 = Color3.fromRGB(74, 46, 118)
	minusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	minusBtn.Font = Enum.Font.GothamBold
	minusBtn.TextSize = 13
	minusBtn.Text = "-"
	minusBtn.BorderSizePixel = 0
	minusBtn.Parent = row

	local mCorner = Instance.new("UICorner")
	mCorner.CornerRadius = UDim.new(0, 5)
	mCorner.Parent = minusBtn

	local valLbl = Instance.new("TextLabel")
	valLbl.Size = UDim2.new(1, -60, 1, 0)
	valLbl.Position = UDim2.fromOffset(30, 0)
	valLbl.BackgroundColor3 = Color3.fromRGB(36, 23, 56)
	valLbl.TextColor3 = Color3.fromRGB(255, 255, 255)
	valLbl.Font = Enum.Font.GothamMedium
	valLbl.TextSize = 11
	valLbl.Text = string.format("%s: %d", labelText, getVal())
	valLbl.BorderSizePixel = 0
	valLbl.Parent = row

	local vCorner = Instance.new("UICorner")
	vCorner.CornerRadius = UDim.new(0, 5)
	vCorner.Parent = valLbl

	local plusBtn = Instance.new("TextButton")
	plusBtn.Size = UDim2.fromOffset(28, 24)
	plusBtn.Position = UDim2.new(1, -28, 0, 0)
	plusBtn.BackgroundColor3 = Color3.fromRGB(74, 46, 118)
	plusBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
	plusBtn.Font = Enum.Font.GothamBold
	plusBtn.TextSize = 13
	plusBtn.Text = "+"
	plusBtn.BorderSizePixel = 0
	plusBtn.Parent = row

	local pCorner = Instance.new("UICorner")
	pCorner.CornerRadius = UDim.new(0, 5)
	pCorner.Parent = plusBtn

	local function refresh(newVal)
		local clamped = math.clamp(newVal, minVal, maxVal)
		setVal(clamped)
		valLbl.Text = string.format("%s: %d", labelText, clamped)
	end

	minusBtn.MouseButton1Click:Connect(function()
		if not destroyed then
			refresh(getVal() - step)
		end
	end)
	plusBtn.MouseButton1Click:Connect(function()
		if not destroyed then
			refresh(getVal() + step)
		end
	end)
end

-- Feature Mode Controls
__PR_makeThreeModeFeature("FOV Circle", "fovCircle")
__PR_makeThreeModeFeature("Lead Marker", "leadMarker")
__PR_makeThreeModeFeature("Ping Lead", "pingLead")
__PR_makeThreeModeFeature("Silent Aim", "silentAim")
__PR_makeThreeModeFeature("Look Hitbox", "hitbox")
__PR_makeThreeModeFeature("Flash Shield", "flashShield")
__PR_makeThreeModeFeature("Stuns Counter", "stunsCounter")
__PR_makeThreeModeFeature("Monster Radar", "threatRadar")
__PR_makeThreeModeFeature("Jesus Walk", "jesusWalk")
__PR_makeThreeModeFeature("Player Dodge", "dodge")
__PR_makeThreeModeFeature("Auto Custard", "autoCustard")
__PR_makeThreeModeFeature("Auto Target", "autoTarget")
__PR_makeThreeModeFeature("Ability Aimbot", "aimbot")
__PR_makeThreeModeFeature("ESP", "esp")
__PR_makeThreeModeFeature("Auto Rumble", "autoRumble")
__PR_makeThreeModeFeature("Auto Doors", "autoDoors")

-- Sub-toggles
local ESP_TARGET_MODES = { "BOTH", "PLAYERS", "MONSTERS" }
function __PR_syncEspTargetMode(modeIdx)
	config.espTargetMode = ((modeIdx - 1) % #ESP_TARGET_MODES) + 1
	local mName = ESP_TARGET_MODES[config.espTargetMode]
	config.espPlayers = (mName == "BOTH" or mName == "PLAYERS")
	config.espMonsters = (mName == "BOTH" or mName == "MONSTERS")
	lastEspScanClock = 0
	return mName
end

local espSelectBtn = Instance.new("TextButton")
espSelectBtn.LayoutOrder = __PR_nextOrder()
espSelectBtn.Size = UDim2.new(1, 0, 0, 24)
espSelectBtn.BackgroundColor3 = Color3.fromRGB(88, 48, 152)
espSelectBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
espSelectBtn.Font = Enum.Font.GothamMedium
espSelectBtn.TextSize = 11
espSelectBtn.Text = "ESP Target: " .. __PR_syncEspTargetMode(config.espTargetMode)
espSelectBtn.BorderSizePixel = 0
espSelectBtn.Parent = panel

local espSelectCorner = Instance.new("UICorner")
espSelectCorner.CornerRadius = UDim.new(0, 5)
espSelectCorner.Parent = espSelectBtn

espSelectBtn.MouseButton1Click:Connect(function()
	if destroyed then
		return
	end
	local nextName = __PR_syncEspTargetMode(config.espTargetMode + 1)
	espSelectBtn.Text = "ESP Target: " .. nextName
	__PR_showFeatureWarning("ESP Target (" .. nextName .. ")", true)
end)
__PR_makeSimpleToggle("Opposite Team", config.oppositeTeamOnly, function(v)
	config.oppositeTeamOnly = v
end)
__PR_makeSimpleToggle("Mobile Touch Pad", isTouchDevice, function(v)
	mobilePad.Visible = v
end)
__PR_makeSimpleToggle("LiDAR Lasers", config.lidarShowLasers, function(v)
	config.lidarShowLasers = v
	if not v then
		for _, p in ipairs(pooledLaserParts) do
			p.CFrame = CFrame.new(0, -5000, 0)
		end
	end
end)

__PR_makeStepper("FOV Radius", 20, 40, 420, function()
	return config.fovRadiusPx
end, function(v)
	config.fovRadiusPx = v
end)
__PR_makeStepper("Hook Speed", 20, 40, 550, function()
	return config.hookSpeed
end, function(v)
	config.hookSpeed = v
end)

-- Character Spawn Selector Row
local charRow = Instance.new("Frame")
charRow.LayoutOrder = __PR_nextOrder()
charRow.Size = UDim2.new(1, 0, 0, 24)
charRow.BackgroundTransparency = 1
charRow.Parent = panel

local prevCharBtn = Instance.new("TextButton")
prevCharBtn.Size = UDim2.fromOffset(28, 24)
prevCharBtn.BackgroundColor3 = Color3.fromRGB(74, 46, 118)
prevCharBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
prevCharBtn.Font = Enum.Font.GothamBold
prevCharBtn.TextSize = 13
prevCharBtn.Text = "<"
prevCharBtn.BorderSizePixel = 0
prevCharBtn.Parent = charRow

local prevCorner = Instance.new("UICorner")
prevCorner.CornerRadius = UDim.new(0, 5)
prevCorner.Parent = prevCharBtn

local spawnCharBtn = Instance.new("TextButton")
spawnCharBtn.Size = UDim2.new(1, -60, 1, 0)
spawnCharBtn.Position = UDim2.fromOffset(30, 0)
spawnCharBtn.BackgroundColor3 = Color3.fromRGB(50, 78, 120)
spawnCharBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
spawnCharBtn.Font = Enum.Font.GothamMedium
spawnCharBtn.TextSize = 11
spawnCharBtn.Text = "Spawn: " .. CHARACTER_LIST[config.charIndex]
spawnCharBtn.BorderSizePixel = 0
spawnCharBtn.Parent = charRow

local spawnCorner = Instance.new("UICorner")
spawnCorner.CornerRadius = UDim.new(0, 5)
spawnCorner.Parent = spawnCharBtn

local nextCharBtn = Instance.new("TextButton")
nextCharBtn.Size = UDim2.fromOffset(28, 24)
nextCharBtn.Position = UDim2.new(1, -28, 0, 0)
nextCharBtn.BackgroundColor3 = Color3.fromRGB(74, 46, 118)
nextCharBtn.TextColor3 = Color3.fromRGB(255, 255, 255)
nextCharBtn.Font = Enum.Font.GothamBold
nextCharBtn.TextSize = 13
nextCharBtn.Text = ">"
nextCharBtn.BorderSizePixel = 0
nextCharBtn.Parent = charRow

local nextCorner = Instance.new("UICorner")
nextCorner.CornerRadius = UDim.new(0, 5)
nextCorner.Parent = nextCharBtn

function __PR_refreshCharBtn()
	spawnCharBtn.Text = "Spawn: " .. CHARACTER_LIST[config.charIndex]
end

prevCharBtn.MouseButton1Click:Connect(function()
	if not destroyed then
		config.charIndex = ((config.charIndex - 2) % #CHARACTER_LIST) + 1
		__PR_refreshCharBtn()
	end
end)

nextCharBtn.MouseButton1Click:Connect(function()
	if not destroyed then
		config.charIndex = (config.charIndex % #CHARACTER_LIST) + 1
		__PR_refreshCharBtn()
	end
end)

spawnCharBtn.MouseButton1Click:Connect(function()
	if not destroyed then
		local chosen = CHARACTER_LIST[config.charIndex]
		pcall(function()
			local args = { chosen }
			ReplicatedStorage:WaitForChild("Remotes"):WaitForChild("sendCharacterSpawnRequest"):FireServer(unpack(args))
		end)
	end
end)

local telemetryLabel = Instance.new("TextLabel")
telemetryLabel.LayoutOrder = __PR_nextOrder()
telemetryLabel.Size = UDim2.new(1, 0, 0, 18)
telemetryLabel.BackgroundTransparency = 1
telemetryLabel.Text = "FPS: 60 | Dist: -- | Spd: --"
telemetryLabel.TextColor3 = Color3.fromRGB(255, 195, 95)
telemetryLabel.TextXAlignment = Enum.TextXAlignment.Left
telemetryLabel.Font = Enum.Font.GothamMedium
telemetryLabel.TextSize = 11
telemetryLabel.Parent = panel

local statusLabel = Instance.new("TextLabel")
statusLabel.LayoutOrder = __PR_nextOrder()
statusLabel.Size = UDim2.new(1, 0, 0, 18)
statusLabel.BackgroundTransparency = 1
statusLabel.Text = "Status: Ready"
statusLabel.TextColor3 = Color3.fromRGB(180, 220, 255)
statusLabel.TextXAlignment = Enum.TextXAlignment.Left
statusLabel.Font = Enum.Font.Gotham
statusLabel.TextSize = 11
statusLabel.Parent = panel

local creditDivider = Instance.new("Frame")
creditDivider.Name = "CreditDivider"
creditDivider.LayoutOrder = __PR_nextOrder()
creditDivider.Size = UDim2.new(0.85, 0, 0, 1)
creditDivider.BackgroundColor3 = Color3.fromRGB(152, 92, 245)
creditDivider.BackgroundTransparency = 0.45
creditDivider.BorderSizePixel = 0
creditDivider.Parent = panel

local creditLabel = Instance.new("TextLabel")
creditLabel.Name = "FooterCredit"
creditLabel.LayoutOrder = __PR_nextOrder()
creditLabel.Size = UDim2.new(1, 0, 0, 24)
creditLabel.BackgroundTransparency = 1
creditLabel.Text = FOOTER_CREDIT
creditLabel.TextColor3 = Color3.fromRGB(210, 165, 255)
creditLabel.TextXAlignment = Enum.TextXAlignment.Center
creditLabel.TextYAlignment = Enum.TextYAlignment.Center
creditLabel.Font = Enum.Font.GothamBold
creditLabel.TextSize = 11
creditLabel.Parent = panel

-- Finalize the menu only after every UI element has been created.
-- This also repairs a parent/visibility change caused during startup.
task.defer(function()
	if destroyed then return end

	if not screenGui.Parent or screenGui.Parent ~= playerGui then
		local ok, err = pcall(function()
			screenGui.Parent = playerGui
		end)
		if not ok then
			warn("[Project REDEMPTION] Could not restore ScreenGui parent: " .. tostring(err))
		end
	end

	screenGui.Enabled = true
	screenGui.DisplayOrder = 999999
	miniBox.Visible = true
	panel.Visible = true
	panel.Position = UDim2.fromOffset(16, 56)
	panel.ZIndex = 2
	minimized = false
end)

-- Pre-Build Pooled Sticky Directional Force Shield Once at Startup
function __PR_initPooledStickyShield()
	if pooledShieldPart and pooledShieldPart.Parent then
		return
	end

	local W, H = 720, 600
	local CUT = 46
	local HEX_R = 24
	local HEX_THICK = 3
	local CRACK_COUNT = 8

	local HEX_COLOR = Color3.fromRGB(255, 85, 25)
	local GLOW_COLOR = Color3.fromRGB(255, 130, 0)
	local HOT_COLOR = Color3.fromRGB(255, 225, 90)
	local EDGE_COLOR = Color3.fromRGB(255, 190, 30)

	local rng = Random.new(1337)

	local function inside(x, y, margin)
		local dx = math.min(x, W - x)
		local dy = math.min(y, H - y)
		return dx >= margin and dy >= margin and (dx + dy) >= (CUT + margin)
	end

	local function line(parent, x1, y1, x2, y2, thick, color, transp, z)
		local dx, dy = x2 - x1, y2 - y1
		local len = math.sqrt(dx * dx + dy * dy)
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset((x1 + x2) / 2, (y1 + y2) / 2)
		f.Size = UDim2.fromOffset(len + thick * 0.6, thick)
		f.Rotation = math.deg(math.atan2(dy, dx))
		f.BackgroundColor3 = color
		f.BackgroundTransparency = transp
		f.BorderSizePixel = 0
		f.ZIndex = z
		f.Parent = parent
		return f
	end

	local part = Instance.new("Part")
	part.Name = "RedemptionStickyShield"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Transparency = 1
	part.Size = SHIELD_PART_SIZE
	part.CFrame = CFrame.new(0, -5000, 0)
	part.Parent = workspace

	table.clear(pooledShieldGroups)
	table.clear(pooledShieldHexLines)
	table.clear(pooledShieldFlickerCores)

	local function buildFace(face)
		local gui = Instance.new("SurfaceGui")
		gui.Name = "ShieldFace"
		gui.Face = face
		gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
		gui.CanvasSize = Vector2.new(W, H)
		gui.LightInfluence = 0
		gui.Brightness = 1.6
		gui.AlwaysOnTop = false
		gui.Enabled = false
		gui.Adornee = part
		gui.Parent = part

		local group = Instance.new("CanvasGroup")
		group.BackgroundTransparency = 1
		group.Size = UDim2.fromScale(1, 1)
		group.GroupTransparency = 1
		group.Parent = gui
		table.insert(pooledShieldGroups, group)

		for y = 0, H - 1, 8 do
			local cy = y + 4
			local inset = math.max(0, CUT - math.min(cy, H - cy))
			local s = Instance.new("Frame")
			s.BorderSizePixel = 0
			s.Position = UDim2.fromOffset(inset, y)
			s.Size = UDim2.fromOffset(W - inset * 2, 8)
			local mid = 1 - math.abs(cy - H / 2) / (H / 2)
			s.BackgroundColor3 = Color3.fromRGB(math.floor(28 + mid * 22), math.floor(4 + mid * 4), 2)
			s.BackgroundTransparency = 0.08
			s.ZIndex = 1
			s.Parent = group
		end

		local colStep = HEX_R * 1.5
		local rowStep = math.sqrt(3) * HEX_R
		for col = -1, math.ceil(W / colStep) + 1 do
			for row = -1, math.ceil(H / rowStep) + 1 do
				local cx = col * colStep
				local cy = row * rowStep + (col % 2) * rowStep / 2
				for k = 0, 2 do
					local a1 = math.rad(60 * k)
					local a2 = math.rad(60 * (k + 1))
					local x1, y1 = cx + HEX_R * math.cos(a1), cy + HEX_R * math.sin(a1)
					local x2, y2 = cx + HEX_R * math.cos(a2), cy + HEX_R * math.sin(a2)
					if inside((x1 + x2) / 2, (y1 + y2) / 2, 8) then
						local l = line(group, x1, y1, x2, y2, HEX_THICK, HEX_COLOR, 0.15, 2)
						table.insert(pooledShieldHexLines, { frame = l, x = cx })
					end
				end
			end
		end

		local function crack(x, y, heading, steps, depth)
			for _ = 1, steps do
				local len = rng:NextNumber(16, 30)
				local nx = x + math.cos(heading) * len
				local ny = y + math.sin(heading) * len
				if not inside(nx, ny, 14) then
					break
				end
				line(group, x, y, nx, ny, 10, GLOW_COLOR, 0.72, 3)
				local core = line(group, x, y, nx, ny, 3, HOT_COLOR, 0.05, 4)
				table.insert(pooledShieldFlickerCores, { frame = core, seed = rng:NextNumber(0, 10) })
				x, y = nx, ny
				heading = heading + math.rad(rng:NextNumber(-38, 38))
				if depth < 2 and rng:NextNumber() < 0.14 then
					crack(x, y, heading + math.rad(rng:NextNumber(-70, 70)), rng:NextInteger(3, 8), depth + 1)
				end
			end
		end
		for _ = 1, CRACK_COUNT do
			crack(rng:NextNumber(60, W - 60), rng:NextNumber(60, H - 60), rng:NextNumber(0, math.pi * 2), rng:NextInteger(8, 18), 0)
		end

		local pts = {
			Vector2.new(CUT, 2), Vector2.new(W - CUT, 2), Vector2.new(W - 2, CUT), Vector2.new(W - 2, H - CUT),
			Vector2.new(W - CUT, H - 2), Vector2.new(CUT, H - 2), Vector2.new(2, H - CUT), Vector2.new(2, CUT),
		}
		for i = 1, #pts do
			local a, b = pts[i], pts[i % #pts + 1]
			line(group, a.X, a.Y, b.X, b.Y, 16, GLOW_COLOR, 0.55, 5)
			local edge = line(group, a.X, a.Y, b.X, b.Y, 7, EDGE_COLOR, 0.05, 6)
			table.insert(pooledShieldFlickerCores, { frame = edge, seed = rng:NextNumber(0, 10) })
			line(group, a.X, a.Y, b.X, b.Y, 2, HOT_COLOR, 0, 7)
		end
	end

	buildFace(Enum.NormalId.Front)
	buildFace(Enum.NormalId.Back)

	local light = Instance.new("PointLight")
	light.Name = "RedemptionShieldLight"
	light.Color = GLOW_COLOR
	light.Brightness = 0
	light.Range = 16
	light.Shadows = false
	light.Enabled = false
	light.Parent = part

	local embers = Instance.new("ParticleEmitter")
	embers.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	embers.Color = ColorSequence.new(HOT_COLOR, Color3.fromRGB(255, 70, 0))
	embers.LightEmission = 1
	embers.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25),
		NumberSequenceKeypoint.new(1, 0),
	})
	embers.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.1),
		NumberSequenceKeypoint.new(1, 1),
	})
	embers.Lifetime = NumberRange.new(0.5, 1.1)
	embers.Speed = NumberRange.new(0.5, 2)
	embers.Acceleration = Vector3.new(0, 3, 0)
	embers.SpreadAngle = Vector2.new(180, 180)
	embers.Rate = 20
	embers.Enabled = false
	embers.Parent = part

	pooledShieldPart = part
	pooledShieldLight = light
	pooledShieldEmbers = embers
end

task.defer(__PR_initPooledStickyShield)

-- Input & Movement Helpers (PC + Mobile)
function __PR_setMoveKeyState(keyCode, down)
	if heldMoveKeys[keyCode] == down then
		return
	end
	heldMoveKeys[keyCode] = down
	if UserInputService.KeyboardEnabled then
		pcall(function()
			__PR_sendVirtualKeyEvent(down, keyCode)
		end)
	end
end

function __PR_releaseAllMoveKeys()
	activeAutoMoveDir = nil
	for kc, isDown in pairs(heldMoveKeys) do
		if isDown then
			heldMoveKeys[kc] = false
			if UserInputService.KeyboardEnabled then
				pcall(function()
					__PR_sendVirtualKeyEvent(false, kc)
				end)
			end
		end
	end
end

function __PR_triggerSmartJump(now, hum)
	if (now - lastAutoJumpClock) < 0.32 then
		return
	end
	lastAutoJumpClock = now
	if hum and hum.Health > 0 then
		hum.Jump = true
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Jumping)
		end)
	end
	if UserInputService.KeyboardEnabled then
		pcall(function()
			__PR_sendVirtualKeyEvent(true, Enum.KeyCode.Space)
			task.delay(0.04, function()
				pcall(function()
					__PR_sendVirtualKeyEvent(false, Enum.KeyCode.Space)
				end)
			end)
		end)
	end
end

function __PR_applyWasdSteering(myRoot, myHum, steerDir, wantSprint, customSpeed)
	local flatSteer = Vector3.new(steerDir.X, 0, steerDir.Z)
	if flatSteer.Magnitude < 0.05 then
		__PR_releaseAllMoveKeys()
		return
	end
	flatSteer = flatSteer.Unit
	activeAutoMoveDir = flatSteer

	if myHum and myHum.Health > 0 then
		local desiredSpd = (type(customSpeed) == "number" and customSpeed > 0)
			and customSpeed
			or ((wantSprint and { (math.max(baseWalkSpeed + sprintSpeedBoost, 22)) } or { baseWalkSpeed })[1])
		if isAbilitySpeedActive() then
			local boostSpd = math.max(myHum.WalkSpeed, abilityObservedMaxSpeed, config.abilityMinBoostSpeed, desiredSpd)
			abilityObservedMaxSpeed = boostSpd
			if myHum.WalkSpeed < boostSpd - 0.1 then
				myHum.WalkSpeed = boostSpd
			end
		elseif math.abs(myHum.WalkSpeed - desiredSpd) > 0.25 then
			myHum.WalkSpeed = desiredSpd
		end
		myHum:Move(flatSteer, false)
	end

	local cam = workspace.CurrentCamera
	local refCf = (cam and { cam.CFrame } or { myRoot.CFrame })[1]
	local forward = Vector3.new(refCf.LookVector.X, 0, refCf.LookVector.Z)
	if forward.Magnitude < 1e-4 then
		forward = Vector3.new(0, 0, -1)
	else
		forward = forward.Unit
	end
	local right = Vector3.new(refCf.RightVector.X, 0, refCf.RightVector.Z)
	if right.Magnitude < 1e-4 then
		right = Vector3.new(1, 0, 0)
	else
		right = right.Unit
	end

	local fwdDot = flatSteer:Dot(forward)
	local rightDot = flatSteer:Dot(right)

	local wantW = fwdDot > 0.22
	local wantS = fwdDot < -0.22
	local wantD = rightDot > 0.22
	local wantA = rightDot < -0.22

	__PR_setMoveKeyState(Enum.KeyCode.W, wantW)
	__PR_setMoveKeyState(Enum.KeyCode.A, wantA)
	__PR_setMoveKeyState(Enum.KeyCode.S, wantS)
	__PR_setMoveKeyState(Enum.KeyCode.D, wantD)
	__PR_setMoveKeyState(Enum.KeyCode.LeftShift, (wantSprint or (type(customSpeed) == "number" and customSpeed > baseWalkSpeed + 1)) and (wantW or wantA or wantS or wantD))
end

-- Pooled LiDAR Laser Visuals
function __PR_clearLidarLasers()
	for _, p in ipairs(pooledLaserParts) do
		if p and p.Parent then
			p.CFrame = CFrame.new(0, -5000, 0)
		end
	end
	if lidarLaserFolder and lidarLaserFolder.Parent then
		lidarLaserFolder:Destroy()
	end
	lidarLaserFolder = nil
	table.clear(pooledLaserParts)
end

function __PR_ensurePooledLaserPart(index)
	local existing = pooledLaserParts[index]
	if existing and existing.Parent then
		return existing
	end
	if not lidarLaserFolder or not lidarLaserFolder.Parent then
		lidarLaserFolder = Instance.new("Folder")
		lidarLaserFolder.Name = "RedemptionLidarLasers"
		lidarLaserFolder.Parent = workspace
	end
	local beam = Instance.new("Part")
	beam.Name = "LidarBeam_" .. tostring(index)
	beam.Anchored = true
	beam.CanCollide = false
	beam.CanQuery = false
	beam.CanTouch = false
	beam.CastShadow = false
	beam.Material = Enum.Material.Neon
	beam.Transparency = 0.45
	beam.CFrame = CFrame.new(0, -5000, 0)
	beam.Parent = lidarLaserFolder
	pooledLaserParts[index] = beam
	return beam
end

function __PR_renderLidarLasers(origin, hits, chosenDir, now)
	if not config.lidarShowLasers or (now - lastLaserDrawClock) < 0.08 then
		return
	end
	lastLaserDrawClock = now

	for i, h in ipairs(hits) do
		local beam = __PR_ensurePooledLaserPart(i)
		local dist = math.max(0.25, (h.hitPos - origin).Magnitude)
		beam.Size = Vector3.new(0.07, 0.07, dist)
		local mid = origin + (h.hitPos - origin).Unit * (dist * 0.5)
		beam.CFrame = CFrame.lookAt(mid, h.hitPos)
		if h.stepHeight > 0 then
			beam.Color = Color3.fromRGB(70, 175, 255)
		elseif h.blocked then
			beam.Color = Color3.fromRGB(255, 65, 65)
		else
			beam.Color = Color3.fromRGB(65, 255, 160)
		end
	end

	local steerBeam = __PR_ensurePooledLaserPart(#hits + 1)
	local steerTargetPos = origin + chosenDir * 6.5
	steerBeam.Size = Vector3.new(0.16, 0.16, 6.5)
	steerBeam.CFrame = CFrame.lookAt(origin + chosenDir * 3.25, steerTargetPos)
	steerBeam.Color = Color3.fromRGB(255, 225, 60)
end

function __PR_triggerLeftClickAttack()
	pcall(function()
		local cam = workspace.CurrentCamera
		local vp = (cam and { cam.ViewportSize } or { (Vector2.new(960, 540)) })[1]
		local cx, cy = vp.X * 0.5, vp.Y * 0.5
		__PR_sendVirtualMouseButtonEvent(cx, cy, 0, true)
		task.delay(0.04, function()
			pcall(function()
				__PR_sendVirtualMouseButtonEvent(cx, cy, 0, false)
			end)
		end)
	end)
end

function __PR_triggerAbilitySpeedWindow(durationSec)
	local now = os.clock()
	local dur = durationSec or config.abilitySpeedDuration
	if (now + dur) > abilitySpeedActiveUntil then
		abilitySpeedActiveUntil = now + dur
	end
end

isAbilitySpeedActive = function(now)
	local t = now or os.clock()
	if t < abilitySpeedActiveUntil then
		return true
	end
	abilityObservedMaxSpeed = 0
	return false
end

function __PR_tapKeybind(keyCode)
	if keyCode == config.hookKey or keyCode == config.secondaryAbilityKey then
		__PR_triggerAbilitySpeedWindow(config.abilitySpeedDuration)
	end
	pcall(function()
		__PR_sendVirtualKeyEvent(true, keyCode)
		task.delay(0.04, function()
			pcall(function()
				__PR_sendVirtualKeyEvent(false, keyCode)
			end)
		end)
	end)
end

function __PR_triggerAbilityKnockdown()
	__PR_tapKeybind(config.hookKey)
end

function __PR_triggerSecondaryAbility()
	__PR_tapKeybind(config.secondaryAbilityKey)
end

-- Mobile Quick Pad Buttons
__PR_makeMobileQuickBtn("DODGE [C]", Color3.fromRGB(50, 115, 85), function()
	local f = features.dodge
	f.modeIndex = 2
	f.keyActive = not f.keyActive
	__PR_refreshAllFeatureButtons()
	__PR_showFeatureWarning(f.label, f.keyActive)
end)

__PR_makeMobileQuickBtn("TARGET [Z]", Color3.fromRGB(130, 85, 40), function()
	local f = features.autoTarget
	f.modeIndex = 2
	f.keyActive = not f.keyActive
	__PR_applyFeatureSideEffects("autoTarget")
	__PR_refreshAllFeatureButtons()
	__PR_showFeatureWarning(f.label, f.keyActive)
end)

__PR_makeMobileQuickBtn("AIMBOT [X]", Color3.fromRGB(130, 45, 55), function()
	local f = features.aimbot
	f.modeIndex = 2
	f.keyActive = not f.keyActive
	__PR_applyFeatureSideEffects("aimbot")
	__PR_refreshAllFeatureButtons()
	__PR_showFeatureWarning(f.label, f.keyActive)
end)

__PR_makeMobileQuickBtn("JUMP", Color3.fromRGB(65, 85, 130), function()
	local char = localPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	__PR_triggerSmartJump(os.clock(), hum)
end)

local setMinimized

__PR_makeMobileQuickBtn("MENU", Color3.fromRGB(45, 45, 58), function()
	setMinimized(not minimized)
end)

-- Locomotion & Walk Animation Recovery
function __PR_isWalkOrRunTrack(track)
	local anim = track.Animation
	local nameStr = (anim and { (tostring(anim.Name)) } or { "" })[1]
	local idStr = (anim and { (tostring(anim.AnimationId)) } or { "" })[1]
	local combined = (nameStr .. " " .. tostring(track.Name) .. " " .. idStr):lower()
	if combined:find("walk") or combined:find("run") or combined:find("strafe") or combined:find("move") then
		return true
	end
	return track.Priority == Enum.AnimationPriority.Movement
end

function __PR_captureWalkTrackIfAny(animator)
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		if __PR_isWalkOrRunTrack(track) then
			savedWalkAnimTrack = track
			return
		end
	end
end

function __PR_forcePlayWalkAnimation(char, hum)
	local animator = cachedAnimator or hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	for _, track in ipairs(animator:GetPlayingAnimationTracks()) do
		if not isMovementOrAttackTrack(track) and isExplicitStunOrKnockdownTrack(track) then
			pcall(function()
				track:Stop(0)
			end)
		elseif __PR_isWalkOrRunTrack(track) and track.IsPlaying and track.Speed < 0.5 then
			pcall(function()
				track:AdjustSpeed(1)
			end)
		end
	end
end

function __PR_clearSlowConstraintsOnCharacter(char)
	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("BodyVelocity") or desc:IsA("BodyPosition") or desc:IsA("BodyGyro") then
			pcall(function()
				desc:Destroy()
			end)
		elseif desc:IsA("LinearVelocity") or desc:IsA("AlignPosition") then
			pcall(function()
				desc.Enabled = false
			end)
		elseif desc:IsA("NumberValue") or desc:IsA("IntValue") then
			local n = desc.Name:lower()
			if (n:find("slow") or n:find("stun") or n:find("speedmod")) and desc.Value < 0 then
				pcall(function()
					desc.Value = 0
				end)
			end
		end
	end
end

function __PR_recoverCharacterLocomotion(char, hum)
	if not char or not hum or hum.Health <= 0 then
		return
	end
	if hum.PlatformStand then
		hum.PlatformStand = false
	end
	if hum.Sit then
		hum.Sit = false
	end

	__PR_clearSlowConstraintsOnCharacter(char)

	local state = hum:GetState()
	if state == Enum.HumanoidStateType.FallingDown
		or state == Enum.HumanoidStateType.Ragdoll
		or state == Enum.HumanoidStateType.PlatformStanding
		or state == Enum.HumanoidStateType.Physics
		or state == Enum.HumanoidStateType.GettingUp
		or state == Enum.HumanoidStateType.Seated
	then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end)
	end

	local targetSpeed = (heldMoveKeys[Enum.KeyCode.LeftShift] and { (baseWalkSpeed + sprintSpeedBoost) } or { baseWalkSpeed })[1]
	if hum.WalkSpeed < targetSpeed - 0.1 then
		hum.WalkSpeed = targetSpeed
	end

	__PR_forcePlayWalkAnimation(char, hum)
end

-- Custard Pool Jesus Walk Engine
function __PR_destroyJesusPlatform()
	if jesusPlatform and jesusPlatform.Parent then
		jesusPlatform:Destroy()
	end
	jesusPlatform = nil
end

function __PR_restoreSuppressedTouchParts()
	for part, originalCanTouch in pairs(suppressedTouchParts) do
		if part and part.Parent then
			pcall(function()
				part.CanTouch = originalCanTouch
			end)
		end
		suppressedTouchParts[part] = nil
	end
end

function __PR_isActualCustardPoolSurface(part)
	if part.Size.X > 160 or part.Size.Z > 160 or part.Size.X < 6 or part.Size.Z < 6 or part.Size.Y > 6 then
		return false
	end

	local n = part.Name:lower()
	local pName = (part.Parent and { (part.Parent.Name:lower()) } or { "" })[1]
	if n:find("custard_neon") or pName:find("custard_neon") then
		return true
	end

	if not part.CanCollide and (n:find("custard") or n:find("liquid") or n:find("pool") or n:find("acid") or n:find("lava")) and not n:find("loc") then
		return true
	end

	return false
end

function __PR_updateJesusWalk(myRoot, myHum, liquidPools)
	if not __PR_isFeatureActive("jesusWalk") or not myRoot or not myHum or myHum.Health <= 0 then
		__PR_destroyJesusPlatform()
		__PR_restoreSuppressedTouchParts()
		return
	end

	local rootPos = myRoot.Position
	local feetY = rootPos.Y - (myHum.HipHeight + myRoot.Size.Y * 0.5)
	local activeSurfaceY = nil
	local activePool = nil
	local activeSuppressedParts = {}

	for i = #liquidPools, 1, -1 do
		do
			local lp = liquidPools[i]
			if not lp or not lp.Parent then
				table.remove(liquidPools, i)
				continue
			end

			local halfX = lp.Size.X * 0.5 + 1.5
			local halfZ = lp.Size.Z * 0.5 + 1.5
			local topY = lp.Position.Y + lp.Size.Y * 0.5

			if math.abs(rootPos.X - lp.Position.X) <= halfX
				and math.abs(rootPos.Z - lp.Position.Z) <= halfZ
				and feetY >= (topY - 4.0)
				and feetY <= (topY + 4.5)
			then
				activeSuppressedParts[lp] = true
				if suppressedTouchParts[lp] == nil then
					suppressedTouchParts[lp] = lp.CanTouch
					pcall(function()
						lp.CanTouch = false
					end)
				end
				if activeSurfaceY == nil or topY > activeSurfaceY then
					activeSurfaceY = topY
					activePool = lp
				end
			end
		end
	end

	local partsToRestore = {}
	for part in pairs(suppressedTouchParts) do
		if not activeSuppressedParts[part] then
			table.insert(partsToRestore, part)
		end
	end
	for _, part in ipairs(partsToRestore) do
		local originalCanTouch = suppressedTouchParts[part]
		if originalCanTouch ~= nil and part.Parent then
			pcall(function()
				part.CanTouch = originalCanTouch
			end)
		end
		suppressedTouchParts[part] = nil
	end

	if activeSurfaceY ~= nil and activePool ~= nil then
		if not jesusPlatform or not jesusPlatform.Parent then
			local plat = Instance.new("Part")
			plat.Name = "RedemptionJesusWalkPlatform"
			plat.Anchored = true
			plat.CanCollide = true
			plat.CanQuery = false
			plat.CanTouch = false
			plat.CastShadow = false
			plat.Transparency = 1
			plat.Size = Vector3.new(12, 1, 12)
			plat.Parent = workspace
			jesusPlatform = plat
		end

		local standOffsetY = myHum.HipHeight + myRoot.Size.Y * 0.5
		local targetRootY = activeSurfaceY + standOffsetY

		if rootPos.Y < (targetRootY - 0.08) then
			myRoot.CFrame = CFrame.new(rootPos.X, targetRootY + 0.05, rootPos.Z) * myRoot.CFrame.Rotation
			local vel = myRoot.AssemblyLinearVelocity
			if vel.Y < 0 then
				myRoot.AssemblyLinearVelocity = Vector3.new(vel.X, 0, vel.Z)
			end
		end

		jesusPlatform.CFrame = CFrame.new(rootPos.X, activeSurfaceY - 0.5, rootPos.Z)
	else
		__PR_destroyJesusPlatform()
	end
end

-- Cleanup Helpers
function __PR_restoreAllHitboxes()
	for part, orig in pairs(modifiedRoots) do
		if part and part.Parent then
			pcall(function()
				part.Size = orig.size
				part.Transparency = orig.transparency
				part.CanCollide = orig.canCollide
			end)
		end
	end
	table.clear(modifiedRoots)
end

function __PR_clearAllEsp()
	for _, objs in pairs(espObjects) do
		if objs.highlight and objs.highlight.Parent then
			objs.highlight:Destroy()
		end
		if objs.billboard and objs.billboard.Parent then
			objs.billboard:Destroy()
		end
	end
	table.clear(espObjects)
end

function __PR_hidePooledShield()
	shieldFadeToken = shieldFadeToken + 1
	shieldActive = false
	if pooledShieldEmbers then
		pooledShieldEmbers.Enabled = false
	end
	if pooledShieldLight then
		pooledShieldLight.Enabled = false
		pooledShieldLight.Brightness = 0
	end
	if pooledShieldPart and pooledShieldPart.Parent then
		for _, ch in ipairs(pooledShieldPart:GetChildren()) do
			if ch:IsA("SurfaceGui") then
				ch.Enabled = false
			end
		end
		pooledShieldPart.CFrame = CFrame.new(0, -5000, 0)
	end
	for _, g in ipairs(pooledShieldGroups) do
		g.GroupTransparency = 1
	end
end

function __PR_destroyPooledShield()
	__PR_hidePooledShield()
	table.clear(pooledShieldGroups)
	table.clear(pooledShieldHexLines)
	table.clear(pooledShieldFlickerCores)
	if pooledShieldPart and pooledShieldPart.Parent then
		pooledShieldPart:Destroy()
	end
	pooledShieldPart = nil
	pooledShieldLight = nil
	pooledShieldEmbers = nil
end

function __PR_restoreHiddenFlashGuis()
	for guiObj, saved in pairs(hiddenFlashGuis) do
		if guiObj and guiObj.Parent then
			pcall(function()
				guiObj.Visible = saved.visible
				if saved.imageTransparency ~= nil and (guiObj:IsA("ImageLabel") or guiObj:IsA("ImageButton")) then
					guiObj.ImageTransparency = saved.imageTransparency
				end
			end)
		end
	end
	table.clear(hiddenFlashGuis)
end

function __PR_restoreWrappedConnections()
	local hookfn = __PR_getExecGlobal("hookfunction")
	if type(hookfn) == "function" then
		for _, entry in pairs(wrappedRemoteConnections) do
			pcall(function()
				hookfn(entry.conn.Function, entry.origFn)
			end)
		end
	end
	table.clear(wrappedRemoteConnections)
end

function __PR_setCursorUnlocked(unlocked)
	cursorUnlocked = unlocked
	if not UserInputService.KeyboardEnabled then
		return
	end
	pcall(function()
		if unlocked then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		else
			UserInputService.MouseBehavior = Enum.MouseBehavior.LockCenter
		end
	end)
end

local panelFadeCache = nil
function __PR_getFadeProperties(guiObject)
	local props = {}
	if guiObject:IsA("GuiObject") then
		props.BackgroundTransparency = guiObject.BackgroundTransparency
	end
	if guiObject:IsA("TextLabel") or guiObject:IsA("TextButton") or guiObject:IsA("TextBox") then
		props.TextTransparency = guiObject.TextTransparency
	end
	if guiObject:IsA("ImageLabel") or guiObject:IsA("ImageButton") then
		props.ImageTransparency = guiObject.ImageTransparency
	end
	if guiObject:IsA("ScrollingFrame") then
		props.ScrollBarImageTransparency = guiObject.ScrollBarImageTransparency
	end
	if guiObject:IsA("UIStroke") then
		props.Transparency = guiObject.Transparency
	end
	return props
end

function __PR_cachePanelFadeProperties()
	if panelFadeCache then return end
	panelFadeCache = {}
	local function addObject(obj)
		local props = __PR_getFadeProperties(obj)
		if next(props) then table.insert(panelFadeCache, { instance = obj, properties = props }) end
	end
	addObject(panel)
	for _, obj in ipairs(panel:GetDescendants()) do addObject(obj) end
end

setMinimized = function(state)
	if destroyed or minimized == state then return end
	minimized = state
	miniBox.Visible = true
	__PR_cachePanelFadeProperties()
	local cache = panelFadeCache or {}
	if minimized then
		for _, entry in ipairs(cache) do
			local goal = {}
			for propertyName in pairs(entry.properties) do goal[propertyName] = 1 end
			pcall(function()
				TweenService:Create(entry.instance, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
			end)
		end
		task.delay(0.23, function()
			if not destroyed and minimized then panel.Visible = false end
		end)
		__PR_setCursorUnlocked(false)
	else
		panel.Visible = true
		for _, entry in ipairs(cache) do
			local startProps, goal = {}, entry.properties
			for propertyName in pairs(goal) do startProps[propertyName] = 1 end
			for propertyName, value in pairs(startProps) do
				pcall(function() (entry.instance)[propertyName] = value end)
			end
			pcall(function()
				TweenService:Create(entry.instance, TweenInfo.new(0.26, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
			end)
		end
	end
end

function __PR_shutdownScript()
	if destroyed then
		return
	end
	destroyed = true
	stopAutoRumbleCleanly()
	lockedAimbotTarget = nil
	autoTargetModel = nil
	savedWalkAnimTrack = nil
	wholeMapSnapshot = nil
	table.clear(latestLidarHits)
	table.clear(featureRefreshers)
	__PR_restoreSuppressedTouchParts()
	__PR_clearLidarLasers()
	__PR_destroyJesusPlatform()
	__PR_releaseAllMoveKeys()

	pcall(function()
		RunService:UnbindFromRenderStep("RedemptionGodAimbot")
	end)

	for _, conn in ipairs(connections) do
		conn:Disconnect()
	end
	table.clear(connections)
	table.clear(cachedSounds)
	table.clear(cachedDoorParts)
	table.clear(cachedLiquidPools)
	table.clear(cachedCustardPickups)
	table.clear(cachedMonsters)
	cachedAnimator = nil

	__PR_restoreWrappedConnections()
	__PR_restoreAllHitboxes()
	__PR_clearAllEsp()
	__PR_destroyPooledShield()
	__PR_restoreHiddenFlashGuis()

	if aimbotHighlight and aimbotHighlight.Parent then
		aimbotHighlight:Destroy()
	end
	aimbotHighlight = nil

	if autoTargetHighlight and autoTargetHighlight.Parent then
		autoTargetHighlight:Destroy()
	end
	autoTargetHighlight = nil

	if UserInputService.KeyboardEnabled then
		pcall(function()
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end)
	end

	if screenGui and screenGui.Parent then
		local fadeList = { screenGui }
		for _, obj in ipairs(screenGui:GetDescendants()) do table.insert(fadeList, obj) end
		for _, obj in ipairs(fadeList) do
			local goal = __PR_getFadeProperties(obj)
			for propertyName in pairs(goal) do goal[propertyName] = 1 end
			if next(goal) then
				pcall(function()
					TweenService:Create(obj, TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), goal):Play()
				end)
			end
		end
		task.wait(0.23)
		if screenGui and screenGui.Parent then screenGui:Destroy() end
	end
end

miniBox.MouseButton1Click:Connect(function()
	if not destroyed then
		setMinimized(not minimized)
		if not minimized and UserInputService.KeyboardEnabled then
			__PR_setCursorUnlocked(true)
		end
	end
end)

-- Strict Real Monster Classifier (Rejects map props/objects; requires real character/monster model + living Humanoid)
function __PR_isPropOrMapObjectName(nameLower)
	return nameLower:find("prop") ~= nil
		or nameLower:find("barrel") ~= nil
		or nameLower:find("decal") ~= nil
		or nameLower:find("wall") ~= nil
		or nameLower:find("ground") ~= nil
		or nameLower:find("custardloc") ~= nil
		or nameLower:find("custard_neon") ~= nil
		or nameLower:find("door") ~= nil
		or nameLower:find("tube") ~= nil
		or nameLower:find("cover") ~= nil
		or nameLower:find("metal") ~= nil
		or nameLower:find("light") ~= nil
		or nameLower:find("spawn") ~= nil
		or nameLower:find("part") ~= nil
end

function __PR_isRealMonsterModel(model, hum)
	if not model or not model.Parent or model == localPlayer.Character then
		return false
	end
	if not hum or hum.Health <= 0 or hum.MaxHealth <= 0 then
		return false
	end

	local n = model.Name:lower()
	if __PR_isPropOrMapObjectName(n) then
		return false
	end

	local hasRoot = model:FindFirstChild("HumanoidRootPart") ~= nil or model:FindFirstChild("Torso") ~= nil or model:FindFirstChild("UpperTorso") ~= nil
	local hasHead = model:FindFirstChild("Head") ~= nil
	if not hasRoot and not hasHead then
		return false
	end

	for _, cname in ipairs(CHARACTER_LIST) do
		if n == cname:lower() or n:find(cname:lower()) then
			return true
		end
	end

	if model:GetAttribute("IsMonster") == true or model:GetAttribute("Monster") == true then
		return true
	end

	if n:find("monster") or n:find("tubby") or n:find("enemy") or n:find("boss") or n:find("hunter") or n:find("killer") then
		return true
	end

	local plr = Players:GetPlayerFromCharacter(model)
	if plr ~= nil then
		local team = plr.Team
		if team and (team.Name:lower():find("monster") or team.Name:lower():find("tubby") or team.Name:lower():find("infected")) then
			return true
		end
		return false
	end

	local partCount = 0
	for _, ch in ipairs(model:GetChildren()) do
		if ch:IsA("BasePart") then
			partCount = partCount + 1
		end
	end
	return partCount >= 3
end

function __PR_findModelRootPart(model)
	local hrp = model:FindFirstChild("HumanoidRootPart")
	if hrp and hrp:IsA("BasePart") then
		return hrp
	end
	if model.PrimaryPart and model.PrimaryPart:IsA("BasePart") then
		return model.PrimaryPart
	end
	local torso = model:FindFirstChild("Torso") or model:FindFirstChild("UpperTorso")
	if torso and torso:IsA("BasePart") then
		return torso
	end
	local head = model:FindFirstChild("Head")
	if head and head:IsA("BasePart") then
		return head
	end
	return nil
end

function __PR_scanWholeMapOnce(now)
	if wholeMapSnapshot and (now - lastWorldCacheRefresh) < 3.0 then
		return wholeMapSnapshot
	end
	lastWorldCacheRefresh = now

	local liquidPools = {}
	local custardPickups = {}
	local doorParts = {}
	local rumbleEdges = {}
	local monsters = {}
	local seenMonsterModels = {}

	local minX, minY, minZ = math.huge, math.huge, math.huge
	local maxX, maxY, maxZ = -math.huge, -math.huge, -math.huge

	for _, desc in ipairs(workspace:GetDescendants()) do
		if desc:IsA("BasePart") then
			local pos = desc.Position
			local half = desc.Size * 0.5
			if pos.X - half.X < minX then minX = pos.X - half.X end
			if pos.Y - half.Y < minY then minY = pos.Y - half.Y end
			if pos.Z - half.Z < minZ then minZ = pos.Z - half.Z end
			if pos.X + half.X > maxX then maxX = pos.X + half.X end
			if pos.Y + half.Y > maxY then maxY = pos.Y + half.Y end
			if pos.Z + half.Z > maxZ then maxZ = pos.Z + half.Z end

			local lowerName = desc.Name:lower()
			local parentLower = (desc.Parent and { (desc.Parent.Name:lower()) } or { "" })[1]
			if __PR_isActualCustardPoolSurface(desc) then
				table.insert(liquidPools, desc)
			elseif ((lowerName:find("custard") or parentLower:find("custard") or lowerName:find("tubby") or parentLower:find("pickup")) and not lowerName:find("loc") and not lowerName:find("neon") and not lowerName:find("pool") and not lowerName:find("liquid") and math.max(desc.Size.X, desc.Size.Y, desc.Size.Z) < 12) then
				table.insert(custardPickups, desc)
			elseif lowerName:find("door") or parentLower:find("door") then
				table.insert(doorParts, desc)
			end

			-- Collect standable wall/ledge/platform parts for Auto Rumble edge detection
			if desc.CanCollide and desc.Anchored and desc.Size.X >= 3 and desc.Size.Z >= 3 and desc.Size.Y >= 1.5 and desc.Size.Y <= 45 then
				if not lowerName:find("terrain") and not lowerName:find("baseplate") then
					table.insert(rumbleEdges, desc)
				end
			end
		elseif desc:IsA("Humanoid") then
			local parentModel = desc.Parent
			if parentModel and parentModel:IsA("Model") and not seenMonsterModels[parentModel] then
				if __PR_isRealMonsterModel(parentModel, desc) then
					local root = __PR_findModelRootPart(parentModel)
					if root then
						seenMonsterModels[parentModel] = true
						table.insert(monsters, {
							id = "MON_" .. parentModel:GetDebugId(),
							name = parentModel.Name,
							model = parentModel,
							root = root,
							hum = desc,
						})
					end
				end
			end
		end
	end

	if minX == math.huge then
		minX, minY, minZ = -200, -50, -200
		maxX, maxY, maxZ = 200, 100, 200
	end

	cachedDoorParts = doorParts
	cachedLiquidPools = liquidPools
	cachedCustardPickups = custardPickups
	cachedMonsters = monsters

	local snap = {
		minBound = Vector3.new(minX, minY, minZ),
		maxBound = Vector3.new(maxX, maxY, maxZ),
		liquidPools = liquidPools,
		custardPickups = custardPickups,
		doorParts = doorParts,
		rumbleEdges = rumbleEdges,
		monsters = monsters,
	}
	wholeMapSnapshot = snap
	return snap
end

table.insert(connections, workspace.DescendantAdded:Connect(function(desc)
	if not destroyed and (desc:IsA("Humanoid") or (desc:IsA("BasePart") and __PR_isActualCustardPoolSurface(desc))) then
		lastWorldCacheRefresh = 0
	end
end))

-- Hide Flash / Foot Picture UI During In-Range Stun Window
function __PR_isLikelyFlashOrFootGui(guiObj)
	if guiObj:IsDescendantOf(screenGui) then
		return false
	end
	local n = guiObj.Name:lower()
	if n:find("foot") or n:find("flash") or n:find("stun") or n:find("blind") or n:find("daze") then
		return true
	end
	if guiObj:IsA("ImageLabel") or guiObj:IsA("ImageButton") then
		local img = tostring(guiObj.Image):lower()
		if img:find("foot") or img:find("flash") or img:find("stun") or img:find("blind") then
			return true
		end
		local absPos = guiObj.AbsolutePosition
		local absSize = guiObj.AbsoluteSize
		local vp = (workspace.CurrentCamera and { workspace.CurrentCamera.ViewportSize } or { (Vector2.new(1920, 1080)) })[1]
		local isSmallIcon = absSize.X > 6 and absSize.X <= 280 and absSize.Y > 6 and absSize.Y <= 280
		local nearEdge = absPos.X < vp.X * 0.35 or (absPos.X + absSize.X) > vp.X * 0.65 or absPos.Y < vp.Y * 0.25 or (absPos.Y + absSize.Y) > vp.Y * 0.75
		if isSmallIcon and nearEdge then
			return true
		end
	end
	return false
end

function __PR_hideFlashOrFootGui(guiObj)
	if not __PR_isLikelyFlashOrFootGui(guiObj) then
		return
	end
	if not hiddenFlashGuis[guiObj] then
		local imgT = nil
		if guiObj:IsA("ImageLabel") or guiObj:IsA("ImageButton") then
			imgT = guiObj.ImageTransparency
		end
		hiddenFlashGuis[guiObj] = {
			visible = guiObj.Visible,
			imageTransparency = imgT,
		}
	end
	pcall(function()
		guiObj.Visible = false
		if guiObj:IsA("ImageLabel") or guiObj:IsA("ImageButton") then
			guiObj.ImageTransparency = 1
		end
	end)
end

function __PR_suppressFlashGuisDuringWindow()
	if destroyed or not __PR_isFeatureActive("flashShield") or os.clock() >= stunActiveUntil then
		return
	end
	for _, child in ipairs(playerGui:GetChildren()) do
		if child:IsA("ScreenGui") and child ~= screenGui then
			for _, desc in ipairs(child:GetDescendants()) do
				if desc:IsA("GuiObject") then
					__PR_hideFlashOrFootGui(desc)
				end
			end
		end
	end
end

-- Movement & Attack Preservation
isMovementOrAttackTrack = function(track)
	if track.Priority == Enum.AnimationPriority.Core or track.Priority == Enum.AnimationPriority.Movement then
		return true
	end
	local anim = track.Animation
	local nameStr = (anim and { (tostring(anim.Name)) } or { "" })[1]
	local idStr = (anim and { (tostring(anim.AnimationId)) } or { "" })[1]
	local combined = (nameStr .. " " .. tostring(track.Name) .. " " .. idStr):lower()

	if combined:find("walk")
		or combined:find("back")
		or combined:find("forward")
		or combined:find("strafe")
		or combined:find("run")
		or combined:find("idle")
		or combined:find("jump")
		or combined:find("fall")
		or combined:find("climb")
		or combined:find("swim")
		or combined:find("move")
		or combined:find("attack")
		or combined:find("swing")
		or combined:find("slash")
		or combined:find("punch")
		or combined:find("shoot")
		or combined:find("fire")
		or combined:find("ability")
		or combined:find("hook")
		or combined:find("kick")
		or combined:find("throw")
	then
		return true
	end

	return false
end

isExplicitStunOrKnockdownTrack = function(track)
	if isMovementOrAttackTrack(track) then
		return false
	end
	local anim = track.Animation
	local nameStr = (anim and { (tostring(anim.Name)) } or { "" })[1]
	local combined = (nameStr .. " " .. tostring(track.Name)):lower()
	return combined:find("stun") ~= nil
		or combined:find("flash") ~= nil
		or combined:find("blind") ~= nil
		or combined:find("daze") ~= nil
		or combined:find("knock") ~= nil
		or combined:find("down") ~= nil
		or combined:find("ragdoll") ~= nil
end

function __PR_stopStunTrack(track, learnId)
	if isMovementOrAttackTrack(track) then
		return
	end
	local anim = track.Animation
	local idStr = (anim and { (tostring(anim.AnimationId)) } or { "" })[1]
	if learnId and idStr ~= "" then
		blockedStunAnimIds[idStr] = true
	end
	pcall(function()
		track:Stop(0)
	end)
end

function __PR_handleLocalTrack(track)
	if destroyed or not __PR_isFeatureActive("flashShield") then
		return
	end
	if isMovementOrAttackTrack(track) then
		if __PR_isWalkOrRunTrack(track) then
			savedWalkAnimTrack = track
		end
		return
	end

	local anim = track.Animation
	local idStr = (anim and { (tostring(anim.AnimationId)) } or { "" })[1]
	if idStr ~= "" and blockedStunAnimIds[idStr] then
		__PR_stopStunTrack(track, false)
		return
	end

	if isExplicitStunOrKnockdownTrack(track) then
		__PR_stopStunTrack(track, true)
	end
end

function __PR_stopCharacterSoundIfStunWindow(sound)
	if destroyed or not __PR_isFeatureActive("flashShield") or os.clock() >= stunActiveUntil then
		return
	end
	pcall(function()
		if sound.IsPlaying then
			sound:Stop()
		end
	end)
end

function __PR_registerBlockedStun(now)
	stunActiveUntil = now + config.stunWindowSec
	wasInStunWindow = true
	if (now - lastStunBlockCountClock) >= 0.2 then
		lastStunBlockCountClock = now
		stunsBlockedCount = stunsBlockedCount + 1
		__PR_refreshStunsCounterHud()
	end
end

-- Stun/Speed/Scream/UI & Post-Stun Normal Walk Animation Guard
-- Permanent Stun/Flash/Slow Prevention (Stops only stun/flash anims; never distorts normal walking)
function __PR_enforceLocalSpeedAndStunGuard(now)
	if not __PR_isFeatureActive("flashShield") or destroyed then
		return
	end

	local char = localPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 then
		return
	end

	local isSprinting = heldMoveKeys[Enum.KeyCode.LeftShift] or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
	local desiredSpeed = (isSprinting and { (math.max(baseWalkSpeed + sprintSpeedBoost, baseWalkSpeed)) } or { baseWalkSpeed })[1]
	if hum.PlatformStand then
		hum.PlatformStand = false
	end
	if hum.Sit then
		hum.Sit = false
	end
	if char then
		__PR_clearSlowConstraintsOnCharacter(char)
	end

	local st = hum:GetState()
	if st == Enum.HumanoidStateType.FallingDown
		or st == Enum.HumanoidStateType.Ragdoll
		or st == Enum.HumanoidStateType.PlatformStanding
		or st == Enum.HumanoidStateType.Physics
		or st == Enum.HumanoidStateType.GettingUp
		or st == Enum.HumanoidStateType.Seated
	then
		pcall(function()
			hum:ChangeState(Enum.HumanoidStateType.Running)
		end)
	end

	if cachedAnimator and cachedAnimator.Parent then
		for _, track in ipairs(cachedAnimator:GetPlayingAnimationTracks()) do
			if not isMovementOrAttackTrack(track) and isExplicitStunOrKnockdownTrack(track) then
				__PR_stopStunTrack(track, true)
			end
		end
	end

	local abilityBoosting = isAbilitySpeedActive(now)
	if abilityBoosting then
		if hum.WalkSpeed > baseWalkSpeed + sprintSpeedBoost + 1 then
			abilityObservedMaxSpeed = math.max(abilityObservedMaxSpeed, hum.WalkSpeed)
		elseif abilityObservedMaxSpeed > desiredSpeed and hum.WalkSpeed < abilityObservedMaxSpeed - 0.1 then
			hum.WalkSpeed = abilityObservedMaxSpeed
		end
	end

	if now < stunActiveUntil then
		local minProtectedSpd = (abilityBoosting and { (math.max(desiredSpeed, abilityObservedMaxSpeed)) } or { desiredSpeed })[1]
		if hum.WalkSpeed < minProtectedSpd - 0.1 then
			hum.WalkSpeed = minProtectedSpd
		end
		for snd in pairs(cachedSounds) do
			if snd.Parent and snd.IsPlaying then
				pcall(function()
					snd:Stop()
				end)
			end
		end
		if (now - lastStunScanClock) >= 0.1 then
			lastStunScanClock = now
			__PR_suppressFlashGuisDuringWindow()
		end
	else
		if next(hiddenFlashGuis) ~= nil then
			__PR_restoreHiddenFlashGuis()
		end
		if wasInStunWindow then
			wasInStunWindow = false
			__PR_clearSlowConstraintsOnCharacter(char)
		end
		if not abilityBoosting and not isSprinting and not activeAutoMoveDir and hum.WalkSpeed > 10 and hum.WalkSpeed <= 24 then
			baseWalkSpeed = hum.WalkSpeed
		end
	end
end

function __PR_bindLocalCharacterGuards(char)
	table.clear(cachedSounds)
	cachedAnimator = nil
	savedWalkAnimTrack = nil
	wasInStunWindow = false

	local hum = char:FindFirstChildOfClass("Humanoid") or char:WaitForChild("Humanoid", 5)
	if not hum then
		return
	end
	if hum.WalkSpeed > 10 then
		baseWalkSpeed = hum.WalkSpeed
	end

	table.insert(connections, hum:GetPropertyChangedSignal("WalkSpeed"):Connect(function()
		if destroyed then
			return
		end
		local now = os.clock()
		local normalCap = baseWalkSpeed + sprintSpeedBoost + 1.5
		-- Detect custom movement system ability speed burst automatically and grant priority window
		if hum.WalkSpeed > normalCap then
			abilityObservedMaxSpeed = math.max(abilityObservedMaxSpeed, hum.WalkSpeed)
			__PR_triggerAbilitySpeedWindow(config.abilitySpeedDuration)
			return
		end
		if isAbilitySpeedActive(now) and abilityObservedMaxSpeed > normalCap and hum.WalkSpeed < abilityObservedMaxSpeed - 0.1 then
			hum.WalkSpeed = abilityObservedMaxSpeed
			return
		end
		if not __PR_isFeatureActive("flashShield") then
			return
		end
		local isSprinting = heldMoveKeys[Enum.KeyCode.LeftShift] or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
		local targetSpd = (isSprinting and { (math.max(baseWalkSpeed + sprintSpeedBoost, baseWalkSpeed)) } or { baseWalkSpeed })[1]
		if now >= stunActiveUntil and not isSprinting and hum.WalkSpeed > 10 and hum.WalkSpeed <= 24 then
			baseWalkSpeed = hum.WalkSpeed
		elseif now < stunActiveUntil and hum.WalkSpeed < targetSpd - 0.1 then
			hum.WalkSpeed = targetSpd
		end
	end))

	table.insert(connections, hum:GetPropertyChangedSignal("PlatformStand"):Connect(function()
		if not destroyed and __PR_isFeatureActive("flashShield") and os.clock() < stunActiveUntil and hum.PlatformStand then
			hum.PlatformStand = false
		end
	end))

	table.insert(connections, hum.StateChanged:Connect(function(_, newState)
		if destroyed then
			return
		end
		if __PR_isFeatureActive("flashShield") and os.clock() < stunActiveUntil and (
			newState == Enum.HumanoidStateType.FallingDown
			or newState == Enum.HumanoidStateType.Ragdoll
			or newState == Enum.HumanoidStateType.PlatformStanding
		) then
			pcall(function()
				hum:ChangeState(Enum.HumanoidStateType.Running)
			end)
		end
	end))

	local function hookSound(sound)
		cachedSounds[sound] = true
		table.insert(connections, sound.Played:Connect(function()
			__PR_stopCharacterSoundIfStunWindow(sound)
		end))
		table.insert(connections, sound:GetPropertyChangedSignal("Playing"):Connect(function()
			if sound.Playing then
				__PR_stopCharacterSoundIfStunWindow(sound)
			end
		end))
	end

	for _, desc in ipairs(char:GetDescendants()) do
		if desc:IsA("Sound") then
			hookSound(desc)
		elseif desc:IsA("Animator") then
			cachedAnimator = desc
			__PR_captureWalkTrackIfAny(desc)
		end
	end

	table.insert(connections, char.DescendantAdded:Connect(function(desc)
		if destroyed then
			return
		end
		if desc:IsA("Sound") then
			hookSound(desc)
			__PR_stopCharacterSoundIfStunWindow(desc)
		elseif desc:IsA("Animator") then
			cachedAnimator = desc
			__PR_captureWalkTrackIfAny(desc)
		end
	end))

	local animator = cachedAnimator or hum:FindFirstChildOfClass("Animator") or hum:WaitForChild("Animator", 5)
	if animator then
		cachedAnimator = animator
		__PR_captureWalkTrackIfAny(animator)
		table.insert(connections, animator.AnimationPlayed:Connect(function(track)
			__PR_handleLocalTrack(track)
		end))
	end
end

table.insert(connections, playerGui.DescendantAdded:Connect(function(desc)
	if destroyed or not __PR_isFeatureActive("flashShield") then
		return
	end
	if desc:IsA("GuiObject") and os.clock() < stunActiveUntil then
		task.defer(function()
			if desc and desc.Parent and os.clock() < stunActiveUntil then
				__PR_hideFlashOrFootGui(desc)
			end
		end)
	end
end))

if localPlayer.Character then
	__PR_bindLocalCharacterGuards(localPlayer.Character)
end
table.insert(connections, localPlayer.CharacterAdded:Connect(function(char)
	if not destroyed then
		stopAutoRumbleCleanly()
		abilitySpeedActiveUntil = 0
		abilityObservedMaxSpeed = 0
		__PR_bindLocalCharacterGuards(char)
		local h = char:FindFirstChildOfClass("Humanoid")
		if h then
			table.insert(connections, h.Died:Connect(function()
				stopAutoRumbleCleanly()
				abilitySpeedActiveUntil = 0
			end))
		end
	end
end))

-- Instant Zero-Lag Pooled Sticky Directional Force Shield Activation
function __PR_triggerStickyFlashShield(sourcePos)
	if not __PR_isFeatureActive("flashShield") or destroyed then
		return
	end
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local dist = (sourcePos - hrp.Position).Magnitude
	if dist > config.flashMaxRange then
		return
	end

	local now = os.clock()
	__PR_registerBlockedStun(now)
	__PR_enforceLocalSpeedAndStunGuard(now)

	if not pooledShieldPart or not pooledShieldPart.Parent then
		__PR_initPooledStickyShield()
	end
	local part = pooledShieldPart
	if not part then
		return
	end

	shieldFadeToken = shieldFadeToken + 1
	local myToken = shieldFadeToken
	shieldActive = true
	shieldStartTime = now

	local worldDir = (dist > 0.05 and { (sourcePos - hrp.Position).Unit } or { hrp.CFrame.LookVector })[1]
	shieldDirLocal = hrp.CFrame:VectorToObjectSpace(worldDir)

	part.Size = SHIELD_PART_SIZE * 0.6
	part.CFrame = CFrame.lookAt(hrp.Position + worldDir * 3.8, hrp.Position + worldDir * 4.8)

	for _, ch in ipairs(part:GetChildren()) do
		if ch:IsA("SurfaceGui") then
			ch.Enabled = true
		end
	end
	for _, g in ipairs(pooledShieldGroups) do
		g.GroupTransparency = 0
	end
	if pooledShieldLight then
		pooledShieldLight.Enabled = true
		pooledShieldLight.Brightness = 2.5
	end
	if pooledShieldEmbers then
		pooledShieldEmbers.Enabled = true
	end

	TweenService:Create(part, TweenInfo.new(0.2, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
		Size = SHIELD_PART_SIZE,
	}):Play()

	task.delay(0.65, function()
		if destroyed or shieldFadeToken ~= myToken or not shieldActive then
			return
		end
		if pooledShieldEmbers then
			pooledShieldEmbers.Enabled = false
		end
		local info = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		for _, g in ipairs(pooledShieldGroups) do
			TweenService:Create(g, info, { GroupTransparency = 1 }):Play()
		end
		if pooledShieldLight then
			TweenService:Create(pooledShieldLight, info, { Brightness = 0 }):Play()
		end
		local sizeTween = TweenService:Create(part, info, { Size = SHIELD_PART_SIZE * 1.1 })
		sizeTween:Play()
		sizeTween.Completed:Connect(function()
			if shieldFadeToken == myToken then
				__PR_hidePooledShield()
			end
		end)
	end)
end

local shieldAnimAcc = 0
function __PR_updateStickyShield(dt, now)
	if not shieldActive or not pooledShieldPart or not pooledShieldPart.Parent then
		return
	end
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		__PR_hidePooledShield()
		return
	end
	local worldDir = hrp.CFrame:VectorToWorldSpace(shieldDirLocal)
	if worldDir.Magnitude < 0.01 then
		worldDir = hrp.CFrame.LookVector
	else
		worldDir = worldDir.Unit
	end
	local pos = hrp.Position + worldDir * 3.8
	pooledShieldPart.CFrame = CFrame.lookAt(pos, pos + worldDir)

	shieldAnimAcc = shieldAnimAcc + dt
	if shieldAnimAcc >= (1 / 20) then
		shieldAnimAcc = 0
		local t = now - shieldStartTime
		for _, h in ipairs(pooledShieldHexLines) do
			local wave = (math.sin(t * 5 - h.x / 55) + 1) * 0.5
			h.frame.BackgroundTransparency = 0.05 + wave * 0.4
		end
		for _, c in ipairs(pooledShieldFlickerCores) do
			local n = math.noise(t * 6, c.seed)
			c.frame.BackgroundTransparency = math.clamp(0.1 + n * 0.5, 0, 0.7)
		end
		if pooledShieldLight and pooledShieldLight.Enabled then
			pooledShieldLight.Brightness = 2.3 + math.sin(t * 9) * 0.5
		end
	end
end

function __PR_extractEffectSourcePos(sourceObj, lightObj)
	if typeof(sourceObj) == "Instance" then
		if sourceObj:IsA("Player") and sourceObj.Character then
			local r = sourceObj.Character:FindFirstChild("HumanoidRootPart")
			if r and r:IsA("BasePart") then
				return r.Position
			end
		elseif sourceObj:IsA("Model") then
			local r = __PR_findModelRootPart(sourceObj)
			if r then
				return r.Position
			end
		elseif sourceObj:IsA("BasePart") then
			return sourceObj.Position
		end
	end
	if typeof(lightObj) == "Instance" and lightObj:IsA("BasePart") then
		return lightObj.Position
	end
	return nil
end

function __PR_isSourceWithinStunRange(sourceObj, lightObj)
	local srcPos = __PR_extractEffectSourcePos(sourceObj, lightObj)
	if not srcPos then
		return true
	end
	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return false
	end
	return (srcPos - hrp.Position).Magnitude <= config.flashMaxRange
end

-- Range-Gated Flash/Stun Signal Interception
task.spawn(function()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 10)
	local effectsEvent = remotes and remotes:FindFirstChild("Effects")
	if not effectsEvent or not effectsEvent:IsA("RemoteEvent") then
		return
	end

	local getconns = __PR_getExecGlobal("getconnections")
	local hookfn = __PR_getExecGlobal("hookfunction")
	local isccl = __PR_getExecGlobal("iscclosure")

	local function wrapSignalConnections(signal)
		if type(getconns) ~= "function" or type(hookfn) ~= "function" then
			return
		end
		for _, conn in ipairs(getconns(signal)) do
			local isC = (type(isccl) == "function" and { (isccl(conn.Function)) } or { false })[1]
			if conn.Function and not wrappedRemoteConnections[conn] and not isC then
				local origFn
				origFn = hookfn(conn.Function, function(effectType, sourceObj, lightObj, ...)
					if not destroyed and __PR_isFeatureActive("flashShield") then
						local effStr = tostring(effectType):lower()
						if effStr:find("flash") or effStr:find("stun") or effStr:find("blind") then
							if __PR_isSourceWithinStunRange(sourceObj, lightObj) then
								local now = os.clock()
								__PR_registerBlockedStun(now)
								local srcPos = __PR_extractEffectSourcePos(sourceObj, lightObj)
								if srcPos then
									__PR_triggerStickyFlashShield(srcPos)
								end
								__PR_enforceLocalSpeedAndStunGuard(now)
								return nil
							end
						end
					end
					return origFn(effectType, sourceObj, lightObj, ...)
				end)
				wrappedRemoteConnections[conn] = { conn = conn, origFn = origFn }
			end
		end
	end

	wrapSignalConnections(effectsEvent.OnClientEvent)

	table.insert(connections, effectsEvent.OnClientEvent:Connect(function(effectType, sourceObj, lightObj)
		if destroyed or not __PR_isFeatureActive("flashShield") then
			return
		end
		local effStr = tostring(effectType):lower()
		if (effStr:find("flash") or effStr:find("stun") or effStr:find("blind")) and __PR_isSourceWithinStunRange(sourceObj, lightObj) then
			local now = os.clock()
			__PR_registerBlockedStun(now)
			local srcPos = __PR_extractEffectSourcePos(sourceObj, lightObj)
			if srcPos then
				__PR_triggerStickyFlashShield(srcPos)
			end
			__PR_enforceLocalSpeedAndStunGuard(now)
		end
	end))
end)

-- Tracking & Kinematics
function __PR_getEstimatedPingSec()
	local ok, rtt = pcall(function()
		return localPlayer:GetNetworkPing()
	end)
	local basePing = (ok and type(rtt) == "number" and rtt > 0 and { rtt } or { 0.05 })[1]
	local pingSec = math.clamp(basePing * config.pingMultiplier, 0, config.maxPingSec)
	local pingMs = math.round(basePing * 1000)
	return pingSec, pingMs
end

function __PR_getOrCreateTracker(id, pos)
	local t = trackers[id]
	if not t then
		t = {
			hasSample = false,
			lastTime = 0,
			lastPos = pos,
			smoothVel = Vector3.zero,
			prevVel = Vector3.zero,
			smoothAccel = Vector3.zero,
			smoothPredPos = pos,
			hasPred = false,
			lastAttackClock = 0,
			attackInterval = 0.85,
		}
		trackers[id] = t
	end
	return t
end

function __PR_detectMonsterAttackCadence(model, tracker, now)
	local hum = model:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if not animator then
		return
	end
	for _, tr in ipairs(animator:GetPlayingAnimationTracks()) do
		if tr.IsPlaying and not __PR_isWalkOrRunTrack(tr) then
			local n = (tr.Name .. " " .. tostring((tr.Animation and { tr.Animation.Name } or { "" })[1])):lower()
			if n:find("attack") or n:find("swing") or n:find("slash") or n:find("hit") or n:find("slam") or n:find("bite") then
				if tracker.lastAttackClock > 0 then
					local dtAtk = now - tracker.lastAttackClock
					if dtAtk > 0.15 and dtAtk < 4.0 then
						tracker.attackInterval = tracker.attackInterval * 0.6 + dtAtk * 0.4
					end
				end
				tracker.lastAttackClock = now
				break
			end
		end
	end
end

function __PR_updateSmoothedVelocity(id, targetRoot, now, model)
	local tracker = __PR_getOrCreateTracker(id, targetRoot.Position)
	local pos = targetRoot.Position
	local vel = targetRoot.AssemblyLinearVelocity

	if model then
		__PR_detectMonsterAttackCadence(model, tracker, now)
	end

	if not tracker.hasSample then
		tracker.hasSample = true
		tracker.lastTime = now
		tracker.lastPos = pos
		tracker.smoothVel = vel
		tracker.prevVel = vel
		tracker.smoothAccel = Vector3.zero
		return tracker.smoothVel, tracker.smoothAccel
	end

	local dt = math.clamp(now - tracker.lastTime, 1 / 240, 0.1)
	tracker.lastTime = now

	local deltaVel = (pos - tracker.lastPos) / dt
	tracker.lastPos = pos

	if vel.Magnitude < 0.5 and deltaVel.Magnitude > 0.5 then
		vel = deltaVel
	end

	local rawAccel = (vel - tracker.prevVel) / dt
	tracker.prevVel = vel

	local velAlpha = 1 - math.exp(-32 * dt)
	local accelAlpha = 1 - math.exp(-16 * dt)
	tracker.smoothVel = tracker.smoothVel:Lerp(vel, velAlpha)
	tracker.smoothAccel = tracker.smoothAccel:Lerp(rawAccel, accelAlpha)
	return tracker.smoothVel, tracker.smoothAccel
end

function __PR_isOppositeTeam(other)
	if not config.oppositeTeamOnly then
		return true
	end
	if localPlayer.Neutral or other.Neutral then
		return false
	end
	if localPlayer.Team and other.Team then
		return localPlayer.Team ~= other.Team
	end
	return true
end

function __PR_getLivingModelRoot(model)
	local hum = model:FindFirstChildOfClass("Humanoid")
	if hum and hum.Health <= 0 then
		return nil
	end
	return __PR_findModelRootPart(model)
end

function __PR_hasLineOfSight(fromPos, targetPart, targetModel)
	if not config.wallCheck then
		return true
	end
	local excluded = {}
	if localPlayer.Character then
		table.insert(excluded, localPlayer.Character)
	end
	table.insert(excluded, targetModel)
	raycastParams.FilterDescendantsInstances = excluded
	return workspace:Raycast(fromPos, targetPart.Position - fromPos, raycastParams) == nil
end

-- Best candidate in FOV (Players + Real Monsters)
function __PR_getBestTargetInFov(radiusPx, allowMonsters)
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end

	local vp = cam.ViewportSize
	local center = Vector2.new(vp.X * 0.5, vp.Y * 0.5)
	local camPos = cam.CFrame.Position
	local maxRangeSq = config.maxRange * config.maxRange

	local best = nil
	local bestDistPx = radiusPx
	local seenModels = {}

	if config.espPlayers or not allowMonsters then
		for _, plr in ipairs(Players:GetPlayers()) do
			do
				if plr == localPlayer or not __PR_isOppositeTeam(plr) then
					continue
				end
				local char = plr.Character
				if not char or Players:GetPlayerFromCharacter(char) ~= plr then
					continue
				end
				local root = __PR_getLivingModelRoot(char)
				if not root then
					continue
				end
				local delta = root.Position - camPos
				if delta:Dot(delta) > maxRangeSq then
					continue
				end
				local screenPos, onScreen = cam:WorldToViewportPoint(root.Position)
				if not onScreen or screenPos.Z <= 0 then
					continue
				end
				local distPx = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
				if distPx <= bestDistPx and __PR_hasLineOfSight(camPos, root, char) then
					seenModels[char] = true
					bestDistPx = distPx
					best = {
						id = "PLR_" .. tostring(plr.UserId),
						name = plr.Name,
						isPlayer = true,
						model = char,
						root = root,
						screenPos = screenPos,
						distPx = distPx,
					}
				end
			end
		end
	end

	if allowMonsters and config.espMonsters then
		for i = #cachedMonsters, 1, -1 do
			do
				local entry = cachedMonsters[i]
				local model = entry.model
				if not __PR_isRealMonsterModel(model, entry.hum) then
					table.remove(cachedMonsters, i)
					continue
				end
				local root = __PR_findModelRootPart(model)
				if not root then
					continue
				end
				entry.root = root
				if seenModels[model] then
					continue
				end
				local delta = root.Position - camPos
				if delta:Dot(delta) > maxRangeSq then
					continue
				end
				local screenPos, onScreen = cam:WorldToViewportPoint(root.Position)
				if not onScreen or screenPos.Z <= 0 then
					continue
				end
				local distPx = (Vector2.new(screenPos.X, screenPos.Y) - center).Magnitude
				if distPx <= bestDistPx and __PR_hasLineOfSight(camPos, root, model) then
					seenModels[model] = true
					bestDistPx = distPx
					best = {
						id = entry.id,
						name = entry.name,
						isPlayer = false,
						model = model,
						root = root,
						screenPos = screenPos,
						distPx = distPx,
					}
				end
			end
		end
	end

	return best
end

-- Aimbot Target Acquisition
function __PR_acquireBestAimbotTarget()
	local fovPick = __PR_getBestTargetInFov(config.aimbotFovPx, true)
	if fovPick then
		return fovPick
	end
	if not config.aimbotFallbackWholeScreen then
		return nil
	end

	local cam = workspace.CurrentCamera
	local myChar = localPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local originPos = (myRoot and myRoot:IsA("BasePart") and { myRoot.Position } or { ((cam and { cam.CFrame.Position } or { Vector3.zero })[1]) })[1]
	local best = nil
	local bestDist = config.maxRange

	for _, plr in ipairs(Players:GetPlayers()) do
		do
			if plr == localPlayer or not __PR_isOppositeTeam(plr) then
				continue
			end
			local char = plr.Character
			if char and Players:GetPlayerFromCharacter(char) == plr then
				local root = __PR_getLivingModelRoot(char)
				if root then
					local d = (root.Position - originPos).Magnitude
					if d < bestDist then
						bestDist = d
						local sp = (cam and { (cam:WorldToViewportPoint(root.Position)) } or { Vector3.zero })[1]
						best = {
							id = "PLR_" .. tostring(plr.UserId),
							name = plr.Name,
							isPlayer = true,
							model = char,
							root = root,
							screenPos = sp,
							distPx = 0,
						}
					end
				end
			end
		end
	end

	if config.espMonsters then
		for i = #cachedMonsters, 1, -1 do
			do
				local entry = cachedMonsters[i]
				local model = entry.model
				if not __PR_isRealMonsterModel(model, entry.hum) then
					table.remove(cachedMonsters, i)
					continue
				end
				local root = __PR_findModelRootPart(model)
				if root then
					local d = (root.Position - originPos).Magnitude
					if d < bestDist then
						bestDist = d
						local sp = (cam and { (cam:WorldToViewportPoint(root.Position)) } or { Vector3.zero })[1]
						best = {
							id = entry.id,
							name = entry.name,
							isPlayer = false,
							model = model,
							root = root,
							screenPos = sp,
							distPx = 0,
						}
					end
				end
			end
		end
	end

	return best
end

-- Map-Aware Auto Target Selector
function __PR_selectBestAutoTarget(snap)
	local fovPick = __PR_getBestTargetInFov(config.aimbotFovPx * 1.4, true)
	if fovPick and fovPick.model then
		return fovPick.model
	end

	local myChar = localPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	if not myRoot or not myRoot:IsA("BasePart") then
		return nil
	end

	local bestModel = nil
	local bestScore = math.huge

	for _, plr in ipairs(Players:GetPlayers()) do
		do
			if plr == localPlayer or not __PR_isOppositeTeam(plr) then
				continue
			end
			local char = plr.Character
			if char then
				local root = __PR_getLivingModelRoot(char)
				if root then
					local d = (root.Position - myRoot.Position).Magnitude
					if d < config.maxRange and d < bestScore then
						bestScore = d
						bestModel = char
					end
				end
			end
		end
	end

	for _, entry in ipairs(snap.monsters) do
		local model = entry.model
		if __PR_isRealMonsterModel(model, entry.hum) then
			local root = __PR_findModelRootPart(model)
			if root then
				local d = (root.Position - myRoot.Position).Magnitude
				-- Prefer monsters that are reachable within map bounds and not trapped behind un-jumped pools if Jesus Walk is off
				local poolPenalty = 0
				if not __PR_isFeatureActive("jesusWalk") then
					for _, lp in ipairs(snap.liquidPools) do
						local toPool = (lp.Position - root.Position).Magnitude
						if toPool < math.max(lp.Size.X, lp.Size.Z) * 0.6 then
							poolPenalty = poolPenalty + 18
						end
					end
				end
				local score = d + poolPenalty
				if d < config.maxRange and score < bestScore then
					bestScore = score
					bestModel = model
				end
			end
		end
	end

	return bestModel
end

-- 360 LiDAR Scan & Map-Aware Steering
function __PR_rotateFlatDir(dir, deg)
	local rad = math.rad(deg)
	local c, s = math.cos(rad), math.sin(rad)
	return Vector3.new(dir.X * c - dir.Z * s, 0, dir.X * s + dir.Z * c).Unit
end

function __PR_computeCustardRepulsion(myRoot, fallbackDir, pools)
	local repel = Vector3.zero
	for i = #pools, 1, -1 do
		do
			local poolPart = pools[i]
			if not poolPart or not poolPart.Parent then
				table.remove(pools, i)
				continue
			end
			local diff = myRoot.Position - poolPart.Position
			local flatDiff = Vector3.new(diff.X, 0, diff.Z)
			local dist = flatDiff.Magnitude
			local safeRadius = math.max(config.custardAvoidRadius, math.max(poolPart.Size.X, poolPart.Size.Z) * 0.65 + 4.0)
			if dist < safeRadius then
				local pushDir = (dist > 0.05 and { flatDiff.Unit } or { (-fallbackDir) })[1]
				local strength = (safeRadius - dist) / safeRadius
				repel = repel + pushDir * (strength * 3.0)
			end
		end
	end
	return repel
end

function __PR_scanLidar360(myRoot, targetRoot, goalDir, now)
	if (now - lastLidarScanClock) < 0.08 and #latestLidarHits > 0 then
		return latestLidarHits
	end
	lastLidarScanClock = now

	local excluded = {}
	if localPlayer.Character then
		table.insert(excluded, localPlayer.Character)
	end
	if targetRoot and targetRoot.Parent then
		table.insert(excluded, targetRoot.Parent)
	end
	raycastParams.FilterDescendantsInstances = excluded

	local origin = myRoot.Position + Vector3.new(0, 0.35, 0)
	local footY = myRoot.Position.Y - 2.6
	local hits = {}
	local count = math.max(12, config.lidarRayCount)

	for i = 0, count - 1 do
		local angleDeg = -180 + (i / count) * 360
		local dir = __PR_rotateFlatDir(goalDir, angleDeg)
		local result = workspace:Raycast(origin, dir * config.lidarRange, raycastParams)

		if result then
			local stepH = 0
			local hitInst = result.Instance
			if hitInst and hitInst:IsA("BasePart") then
				stepH = (hitInst.Position.Y + hitInst.Size.Y * 0.5) - footY
			else
				stepH = (result.Position.Y + 1.8) - footY
			end

			local isClimbableStep = stepH >= 0.55 and stepH <= 7.5 and result.Distance <= 8.5
			local isWallHit = math.abs(result.Normal.Y) < 0.45 and not isClimbableStep and result.Distance < 7.5

			table.insert(hits, {
				angleDeg = angleDeg,
				dir = dir,
				hitPos = result.Position,
				distance = result.Distance,
				blocked = isWallHit,
				normal = result.Normal,
				stepHeight = (isClimbableStep and { stepH } or { 0 })[1],
				hasHeadroom = true,
			})
		else
			table.insert(hits, {
				angleDeg = angleDeg,
				dir = dir,
				hitPos = origin + dir * config.lidarRange,
				distance = config.lidarRange,
				blocked = false,
				normal = Vector3.zero,
				stepHeight = 0,
				hasHeadroom = true,
			})
		end
	end

	latestLidarHits = hits
	return hits
end

function __PR_computeLidarSteering(myRoot, targetRoot, now, hum, snap)
	local toTarget = targetRoot.Position - myRoot.Position
	local flatToTarget = Vector3.new(toTarget.X, 0, toTarget.Z)
	local goalDir = (flatToTarget.Magnitude > 0.05 and { flatToTarget.Unit } or { (Vector3.new(0, 0, -1)) })[1]
	local custardRepel = (__PR_isFeatureActive("jesusWalk") and { Vector3.zero } or { (__PR_computeCustardRepulsion(myRoot, goalDir, snap.liquidPools)) })[1]
	if flatToTarget.Magnitude <= 8.5 then
		local closeDir = goalDir + custardRepel
		closeDir = (closeDir.Magnitude > 0.05 and { closeDir.Unit } or { goalDir })[1]
		if (targetRoot.Position.Y - myRoot.Position.Y) > 1.8 then
			__PR_triggerSmartJump(now, hum)
			return closeDir, true, "Map AutoTarget Jump Close"
		end
		return closeDir, flatToTarget.Magnitude > 2.2, "Map AutoTarget Melee"
	end

	local hits = __PR_scanLidar360(myRoot, targetRoot, goalDir, now)

	local jumpCandidateDir = nil
	local bestJumpScore = -1e9
	local centerBlocked = false
	local wallSlideDir = nil

	for _, h in ipairs(hits) do
		if math.abs(h.angleDeg) <= 25 and h.blocked and h.distance < 6.5 then
			centerBlocked = true
			if math.abs(h.normal.Y) < 0.45 then
				local tangentA = Vector3.new(-h.normal.Z, 0, h.normal.X)
				local tangentB = Vector3.new(h.normal.Z, 0, -h.normal.X)
				local pickTan = (tangentA:Dot(goalDir) >= tangentB:Dot(goalDir) and { tangentA } or { tangentB })[1]
				if pickTan.Magnitude > 0.05 then
					wallSlideDir = pickTan.Unit
				end
			end
		end

		if h.stepHeight > 0.55 and h.stepHeight <= 7.5 and math.abs(h.angleDeg) <= 75 then
			local heightBonus = ((targetRoot.Position.Y - myRoot.Position.Y) > 1.2 and { (h.stepHeight * 1.5) } or { (h.stepHeight * 0.5) })[1]
			local score = h.dir:Dot(goalDir) * 3.5 + heightBonus - h.distance * 0.2
			if score > bestJumpScore then
				bestJumpScore = score
				jumpCandidateDir = h.dir
			end
		end
	end

	local bestRayDir = goalDir
	local bestScore = -1e9

	for _, h in ipairs(hits) do
		local clearance = math.clamp(h.distance / config.lidarRange, 0, 1)
		local align = h.dir:Dot(goalDir)
		local wallPenalty = (h.blocked and { ((1.0 - clearance) * 8.0) } or { 0 })[1]
		local custardAlignPenalty = (custardRepel.Magnitude > 0.1 and { (math.max(0, -h.dir:Dot(custardRepel.Unit)) * 3.5) } or { 0 })[1]
		local turnBias = (math.abs(h.angleDeg) > 15 and { ((h.angleDeg * lastSteerBiasSign) > 0 and 0.25 or -0.1) } or { 0 })[1]
		local score = align * 4.2 + clearance * 3.2 - wallPenalty - custardAlignPenalty + turnBias
		if score > bestScore then
			bestScore = score
			bestRayDir = h.dir
		end
	end

	local finalDir = bestRayDir + custardRepel * 0.65
	if wallSlideDir and centerBlocked then
		finalDir = finalDir * 0.5 + wallSlideDir * 0.8
	end
	if finalDir.Magnitude < 0.05 then
		finalDir = goalDir
	else
		finalDir = finalDir.Unit
	end

	if finalDir:Dot(goalDir) < 0.35 then
		local crossY = goalDir:Cross(finalDir).Y
		if math.abs(crossY) > 0.05 then
			lastSteerBiasSign = crossY > 0 and 1 or -1
		end
	end

	local tag = "Map AutoTarget Steer"
	if jumpCandidateDir and (centerBlocked or (targetRoot.Position.Y - myRoot.Position.Y) > 1.5) then
		__PR_triggerSmartJump(now, hum)
		finalDir = (finalDir * 0.4 + jumpCandidateDir * 0.6).Unit
		tag = "Map AutoTarget Jump"
	elseif centerBlocked then
		tag = lastSteerBiasSign < 0 and "Map AutoTarget Left" or "Map AutoTarget Right"
	elseif (targetRoot.Position.Y - myRoot.Position.Y) > 2.2 and flatToTarget.Magnitude < 20 then
		__PR_triggerSmartJump(now, hum)
		tag = "Map AutoTarget Jump Up"
	end

	__PR_renderLidarLasers(myRoot.Position + Vector3.new(0, 0.35, 0), hits, finalDir, now)
	return finalDir, true, tag
end

-- Monster Dodge for Player (Only active when local player is playing as a player, not a monster)
function __PR_computePlayerMonsterDodge(myRoot, myHum, now, snap)
	if __PR_isLocalPlayerPlayingAsMonster() then
		return Vector3.zero, false, "Dodge: Player Only", nil, nil
	end

	local myPos = myRoot.Position
	local threatVector = Vector3.zero
	local closestDist = nil
	local closestSpeed = nil
	local imminentStrike = false
	local shouldJumpNow = false

	for i = #snap.monsters, 1, -1 do
		do
			local entry = snap.monsters[i]
			local model = entry.model
			if not __PR_isRealMonsterModel(model, entry.hum) then
				table.remove(snap.monsters, i)
				continue
			end

			local root = __PR_findModelRootPart(model)
			if not root then
				continue
			end
			entry.root = root

			local vel, accel = __PR_updateSmoothedVelocity(entry.id, root, now, model)
			local tracker = __PR_getOrCreateTracker(entry.id, root.Position)
			local speed = vel.Magnitude

			local toMe = myPos - root.Position
			local flatToMe = Vector3.new(toMe.X, 0, toMe.Z)
			local dist = flatToMe.Magnitude

			if closestDist == nil or dist < closestDist then
				closestDist = dist
				closestSpeed = speed
			end

			if dist <= config.dodgeThreatRadius then
				local horizon = math.clamp(config.dodgeJukeHorizon + speed * 0.015, 0.25, 1.1)
				local predMonsterPos = root.Position + vel * horizon + accel * (0.5 * horizon * horizon)
				local toPredMe = myPos - predMonsterPos
				local flatPred = Vector3.new(toPredMe.X, 0, toPredMe.Z)
				local predDist = math.max(0.5, flatPred.Magnitude)

				local awayFromMonster = (flatToMe.Magnitude > 0.05 and { flatToMe.Unit } or { (-myRoot.CFrame.LookVector) })[1]
				local awayFromPred = (predDist > 0.05 and { flatPred.Unit } or { awayFromMonster })[1]
				local rightPerp = Vector3.new(-awayFromPred.Z, 0, awayFromPred.X)

				local monsterLook = Vector3.new(root.CFrame.LookVector.X, 0, root.CFrame.LookVector.Z)
				local facingMeDot = (monsterLook.Magnitude > 0.05 and flatToMe.Magnitude > 0.05
					and { (monsterLook.Unit:Dot(-flatToMe.Unit)) } or { 0 })[1]
				local approachDot = (flatToMe.Magnitude > 0.05 and { (vel:Dot(-flatToMe.Unit)) } or { 0 })[1]
				local sinceAtk = now - tracker.lastAttackClock
				local nearStrike = (dist <= config.dodgePanicRadius)
					or (approachDot > 5 and dist < 26)
					or (facingMeDot > 0.65 and dist < 20)
					or (sinceAtk >= tracker.attackInterval * 0.7 and dist < 24)

				if nearStrike then
					imminentStrike = true
					if dist <= 9.5 and (now - lastAutoJumpClock) >= 0.65 then
						shouldJumpNow = true
					end
					if (now - lastJukeFlipClock) >= 0.25 then
						lastJukeFlipClock = now
						currentJukeSign = -currentJukeSign
					end
				end

				local proxWeight = math.clamp((config.dodgeThreatRadius - dist) / config.dodgeThreatRadius, 0.2, 1.0)
				local speedWeight = 1.0 + math.clamp(speed / 24, 0, 1.35)
				local jukeStrength = nearStrike and 1.4 or 0.75

				local combinedEsc = awayFromMonster * 1.4 + awayFromPred * 1.4 + (rightPerp * currentJukeSign) * jukeStrength
				if combinedEsc.Magnitude > 0.01 then
					combinedEsc = combinedEsc.Unit
				end

				local weight = proxWeight * speedWeight * (nearStrike and 2.3 or 1.0)
				threatVector = threatVector + combinedEsc * weight
			end
		end
	end

	if threatVector.Magnitude < 0.05 then
		return Vector3.zero, false, "Dodge: Clear", closestDist, closestSpeed
	end

	local escapeDir = threatVector.Unit
	local custardRepel = (__PR_isFeatureActive("jesusWalk") and { Vector3.zero } or { (__PR_computeCustardRepulsion(myRoot, escapeDir, snap.liquidPools)) })[1]
	escapeDir = escapeDir + custardRepel * 0.7
	if escapeDir.Magnitude > 0.05 then
		escapeDir = escapeDir.Unit
	end

	local hits = __PR_scanLidar360(myRoot, nil, escapeDir, now)
	local bestDir = escapeDir
	local bestScore = -1e9
	local obstacleJumpDir = nil

	for _, h in ipairs(hits) do
		local clearance = math.clamp(h.distance / config.lidarRange, 0, 1)
		local align = h.dir:Dot(escapeDir)
		local wallPen = (h.blocked and { ((1.0 - clearance) * 9.0) } or { 0 })[1]
		local score = align * 4.5 + clearance * 3.5 - wallPen
		if score > bestScore then
			bestScore = score
			bestDir = h.dir
		end
		if h.stepHeight > 0.55 and h.stepHeight <= 7.5 and h.dir:Dot(escapeDir) > 0.35 then
			obstacleJumpDir = h.dir
		end
	end

	if shouldJumpNow then
		__PR_triggerSmartJump(now, myHum)
		if obstacleJumpDir then
			bestDir = (bestDir * 0.65 + obstacleJumpDir * 0.35).Unit
		end
	end

	__PR_renderLidarLasers(myRoot.Position + Vector3.new(0, 0.35, 0), hits, bestDir, now)
	local spdVal = closestSpeed or 0
	local distVal = closestDist or 0
	local tag = (imminentStrike
		and { (string.format("DODGE JUKE! %.0fs/s (%.0fm)", spdVal, distVal)) }
		or { (string.format("DODGE EVADE %.0fs/s (%.0fm)", spdVal, distVal)) })[1]
	return bestDir, true, tag, closestDist, closestSpeed
end

-- Auto Custard Collector
function __PR_computeAutoCustard(myRoot, now, snap)
	local bestPart = nil
	local bestDist = config.custardPickupDist

	for i = #snap.custardPickups, 1, -1 do
		do
			local cp = snap.custardPickups[i]
			if not cp or not cp.Parent then
				table.remove(snap.custardPickups, i)
				continue
			end
			if cp:IsA("BasePart") and cp.Transparency < 0.98 then
				local d = (cp.Position - myRoot.Position).Magnitude
				if d > 0.5 and d < bestDist then
					bestDist = d
					bestPart = cp
				end
			end
		end
	end

	if not bestPart then
		return Vector3.zero, false, "Custard: None Nearby"
	end

	local toCustard = bestPart.Position - myRoot.Position
	local flat = Vector3.new(toCustard.X, 0, toCustard.Z)
	if flat.Magnitude < 0.05 then
		return Vector3.zero, false, "Custard: None Nearby"
	end
	return flat.Unit, true, string.format("Auto Custard (%.0fm)", bestDist)
end

-- Monster & Player Radar Updater (For Player perspective)
function __PR_updateThreatRadar(myRoot, now, snap)
	if not __PR_isFeatureActive("threatRadar") then
		radarFrame.Visible = false
		return
	end
	radarFrame.Visible = true

	if not myRoot then
		radarLabel.Text = "RADAR: NO CHARACTER"
		radarLabel.TextColor3 = Color3.fromRGB(180, 180, 195)
		return
	end

	local nearestMonsterDist = math.huge
	local nearestMonsterSpeed = 0
	local nearestMonsterName = ""
	local monsterCount = 0

	for _, entry in ipairs(snap.monsters) do
		if __PR_isRealMonsterModel(entry.model, entry.hum) then
			local root = __PR_findModelRootPart(entry.model)
			if root then
				monsterCount = monsterCount + 1
				local d = (root.Position - myRoot.Position).Magnitude
				if d < nearestMonsterDist then
					nearestMonsterDist = d
					local tr = trackers[entry.id]
					nearestMonsterSpeed = (tr and { tr.smoothVel.Magnitude } or { root.AssemblyLinearVelocity.Magnitude })[1]
					nearestMonsterName = entry.name
				end
			end
		end
	end

	local monsterModelSet = {}
	for _, entry in ipairs(snap.monsters) do
		if entry.model then
			monsterModelSet[entry.model] = true
		end
	end

	local playerCount = 0
	for _, plr in ipairs(Players:GetPlayers()) do
		if plr ~= localPlayer and plr.Character and not monsterModelSet[plr.Character] and __PR_getLivingModelRoot(plr.Character) ~= nil then
			playerCount = playerCount + 1
		end
	end

	if monsterCount == 0 then
		radarLabel.Text = string.format("RADAR: 0 MON | %d PLR", playerCount)
		radarLabel.TextColor3 = Color3.fromRGB(110, 255, 160)
		radarStroke.Color = Color3.fromRGB(110, 255, 160)
	elseif nearestMonsterDist <= config.dodgePanicRadius then
		radarLabel.Text = string.format("DANGER! %s %.0fm (%.0fs/s) | %dP", nearestMonsterName, nearestMonsterDist, nearestMonsterSpeed, playerCount)
		radarLabel.TextColor3 = Color3.fromRGB(255, 85, 85)
		radarStroke.Color = Color3.fromRGB(255, 70, 70)
	elseif nearestMonsterDist <= config.dodgeThreatRadius then
		radarLabel.Text = string.format("MON %s %.0fm (%.0fs/s) | %dP", nearestMonsterName, nearestMonsterDist, nearestMonsterSpeed, playerCount)
		radarLabel.TextColor3 = Color3.fromRGB(255, 200, 75)
		radarStroke.Color = Color3.fromRGB(255, 180, 50)
	else
		radarLabel.Text = string.format("MON %s %.0fm | %d MON | %d PLR", nearestMonsterName, nearestMonsterDist, monsterCount, playerCount)
		radarLabel.TextColor3 = Color3.fromRGB(140, 225, 255)
		radarStroke.Color = Color3.fromRGB(80, 220, 255)
	end
end

-- ============================================================================
-- AUTO RUMBLE ENGINE (Frame-Accurate Heartbeat Edge High-Jump Technique)
-- ============================================================================
stopAutoRumbleCleanly = function()
	autoRumblePhase = "IDLE"
	autoRumbleTargetEdge = nil
	if autoRumbleConn then
		autoRumbleConn:Disconnect()
		autoRumbleConn = nil
	end
	__PR_releaseAllMoveKeys()
end

-- Ensures legs have CanCollide = false so edge-clipping produces the vertical high-jump impulse
function __PR_setCharacterLegsNoCollide(char, noCollide)
	if not char then
		return
	end
	for _, partName in ipairs({ "Left Leg", "Right Leg", "LeftLowerLeg", "RightLowerLeg", "LeftUpperLeg", "RightUpperLeg", "LeftFoot", "RightFoot" }) do
		local p = char:FindFirstChild(partName)
		if p and p:IsA("BasePart") then
			pcall(function()
				p.CanCollide = not noCollide
			end)
		end
	end
end

-- Computes nearest standable ledge/wall edge point & outward normal from mapped parts
function __PR_findNearestRumbleEdge(myRoot, snap)
	local bestEdge = nil
	local bestDist = config.rumbleEdgeSearchDist
	local myPos = myRoot.Position

	for i = #snap.rumbleEdges, 1, -1 do
		local part = snap.rumbleEdges[i]
		if not part or not part.Parent then
			table.remove(snap.rumbleEdges, i)
		else
			local topY = part.Position.Y + part.Size.Y * 0.5
			local dy = topY - (myPos.Y - 2.8)
			-- Edge top must be near feet height (standable ledge) or slightly below
			if dy >= -6.0 and dy <= 2.5 then
				local localPos = part.CFrame:PointToObjectSpace(myPos)
				local hx, hz = part.Size.X * 0.5, part.Size.Z * 0.5
				local clampedX = math.clamp(localPos.X, -hx, hx)
				local clampedZ = math.clamp(localPos.Z, -hz, hz)

				-- Pick nearest perimeter edge of the top surface
				local distToPosX = math.abs(hx - clampedX)
				local distToNegX = math.abs(-hx - clampedX)
				local distToPosZ = math.abs(hz - clampedZ)
				local distToNegZ = math.abs(-hz - clampedZ)

				local edgeLocalX, edgeLocalZ = clampedX, clampedZ
				local outNormalLocal = Vector3.new(0, 0, -1)
				local minPerim = math.min(distToPosX, distToNegX, distToPosZ, distToNegZ)

				if minPerim == distToPosX then
					edgeLocalX = hx
					outNormalLocal = Vector3.new(1, 0, 0)
				elseif minPerim == distToNegX then
					edgeLocalX = -hx
					outNormalLocal = Vector3.new(-1, 0, 0)
				elseif minPerim == distToPosZ then
					edgeLocalZ = hz
					outNormalLocal = Vector3.new(0, 0, 1)
				else
					edgeLocalZ = -hz
					outNormalLocal = Vector3.new(0, 0, -1)
				end

				local edgeWorld = part.CFrame:PointToWorldSpace(Vector3.new(edgeLocalX, part.Size.Y * 0.5, edgeLocalZ))
				local outNormalWorld = part.CFrame:VectorToWorldSpace(outNormalLocal)
				outNormalWorld = Vector3.new(outNormalWorld.X, 0, outNormalWorld.Z)
				if outNormalWorld.Magnitude > 0.01 then
					outNormalWorld = outNormalWorld.Unit
					local flatDist = (Vector3.new(edgeWorld.X, myPos.Y, edgeWorld.Z) - myPos).Magnitude
					if flatDist < bestDist then
						bestDist = flatDist
						bestEdge = {
							part = part,
							edgePos = edgeWorld,
							outNormal = outNormalWorld,
							standPos = edgeWorld - outNormalWorld * 1.15 + Vector3.new(0, 2.85, 0),
						}
					end
				end
			end
		end
	end

	return bestEdge
end

function __PR_stepAutoRumbleHeartbeat(dt)
	if destroyed or not __PR_isFeatureActive("autoRumble") then
		stopAutoRumbleCleanly()
		return
	end

	local char = localPlayer.Character
	local myRoot = char and char:FindFirstChild("HumanoidRootPart")
	local myHum = char and char:FindFirstChildOfClass("Humanoid")
	if not myRoot or not myRoot:IsA("BasePart") or not myHum or myHum.Health <= 0 then
		stopAutoRumbleCleanly()
		return
	end

	__PR_setCharacterLegsNoCollide(char, true)

	local now = os.clock()
	local snap = __PR_scanWholeMapOnce(now)
	if not autoRumbleTargetEdge or not autoRumbleTargetEdge.part or not autoRumbleTargetEdge.part.Parent then
		autoRumbleTargetEdge = __PR_findNearestRumbleEdge(myRoot, snap)
		autoRumblePhase = "APPROACH_EDGE"
		autoRumbleLastStateClock = now
	end

	local edge = autoRumbleTargetEdge
	if not edge then
		statusLabel.Text = "Auto Rumble: No Standable Edge Nearby"
		__PR_releaseAllMoveKeys()
		return
	end

	local cam = workspace.CurrentCamera
	local myPos = myRoot.Position
	local vel = myRoot.AssemblyLinearVelocity
	local horizSpeed = Vector3.new(vel.X, 0, vel.Z).Magnitude

	-- Signed distance along outward normal to the exact ledge lip (negative = still on ledge, 0 = on lip)
	local relFromEdge = Vector3.new(myPos.X - edge.edgePos.X, 0, myPos.Z - edge.edgePos.Z)
	local signedOutDist = relFromEdge:Dot(edge.outNormal)

	-- Frame-accurate time-to-edge threshold computed from current horizontal speed & frame dt
	local dynamicJumpThreshold = math.clamp(config.rumbleEdgeJumpMargin + horizSpeed * math.max(dt, 1 / 60) * 1.35, 1.1, 3.2)

	if autoRumblePhase == "APPROACH_EDGE" then
		local toStand = Vector3.new(edge.standPos.X - myPos.X, 0, edge.standPos.Z - myPos.Z)
		local distToStand = toStand.Magnitude
		if cam then
			local lookTarget = myPos + edge.outNormal * 12
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, lookTarget)
		end
		if distToStand > 0.75 then
			__PR_applyWasdSteering(myRoot, myHum, toStand.Unit, false, baseWalkSpeed)
			statusLabel.Text = string.format("Rumble: Moving to Edge (%.1fm)", distToStand)
		else
			__PR_releaseAllMoveKeys()
			autoRumblePhase = "STAND_ALIGN"
			autoRumbleLastStateClock = now
		end

	elseif autoRumblePhase == "STAND_ALIGN" then
		-- Stand on the edge facing outward; choose side flick direction (A or D) with best open clearance
		local rightDir = Vector3.new(-edge.outNormal.Z, 0, edge.outNormal.X)
		autoRumbleSideSign = (rightDir:Dot(myRoot.CFrame.RightVector) >= 0 and { 1 } or { -1 })[1]
		if cam then
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, myPos + edge.outNormal * 14)
		end
		if (now - autoRumbleLastStateClock) >= 0.08 then
			autoRumblePhase = "BACK_STEP_JUMP"
			autoRumbleLastStateClock = now
		end
		statusLabel.Text = "Rumble: Standing on Edge"

	elseif autoRumblePhase == "BACK_STEP_JUMP" then
		-- Step backward slightly (-outNormal) and immediately jump at precise edge distance
		__PR_applyWasdSteering(myRoot, myHum, -edge.outNormal, false, baseWalkSpeed)
		if math.abs(signedOutDist) <= dynamicJumpThreshold or (now - autoRumbleLastStateClock) >= 0.09 then
			__PR_triggerSmartJump(now, myHum)
			autoRumblePhase = "AIR_FORWARD_CLIP"
			autoRumbleLastStateClock = now
		end
		statusLabel.Text = "Rumble: Edge Jump!"

	elseif autoRumblePhase == "AIR_FORWARD_CLIP" then
		-- Before landing, press Forward (+outNormal) with LeftShift to build horizontal speed into the edge lip
		__PR_applyWasdSteering(myRoot, myHum, edge.outNormal, true, math.max(baseWalkSpeed + sprintSpeedBoost, 24))
		local feetY = myPos.Y - 2.75
		local nearLipImpact = (math.abs(signedOutDist) <= 1.35 and feetY <= edge.edgePos.Y + 0.65 and vel.Y <= 2.0)
		if nearLipImpact or (now - autoRumbleLastStateClock) >= 0.34 then
			autoRumblePhase = "IMPACT_FLICK"
			autoRumbleLastStateClock = now
		end
		statusLabel.Text = "Rumble: Forward Momentum Clip"

	elseif autoRumblePhase == "IMPACT_FLICK" then
		-- At the exact moment of edge impact, press opposite lateral key (A/D) + camera flick + upward impulse
		local lateralDir = Vector3.new(-edge.outNormal.Z, 0, edge.outNormal.X) * autoRumbleSideSign
		local flickDir = (edge.outNormal * 0.55 + lateralDir * 0.85).Unit
		__PR_applyWasdSteering(myRoot, myHum, flickDir, true, math.max(baseWalkSpeed + sprintSpeedBoost, 26))
		if cam then
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, myPos + flickDir * 15 + Vector3.new(0, 3.5, 0))
		end
		-- Apply high-jump vertical velocity boost when leg-clip impact triggers
		if (now - autoRumbleLastStateClock) <= 0.05 then
			myRoot.AssemblyLinearVelocity = Vector3.new(flickDir.X * 32, math.max(vel.Y, 68), flickDir.Z * 32)
		end
		if (now - autoRumbleLastStateClock) >= 0.22 then
			autoRumblePhase = "COOLDOWN"
			autoRumbleLastStateClock = now
			__PR_releaseAllMoveKeys()
		end
		statusLabel.Text = "Rumble: HIGH JUMP FLICK!"

	elseif autoRumblePhase == "COOLDOWN" then
		if (now - autoRumbleLastStateClock) >= 0.45 then
			autoRumbleTargetEdge = nil
			autoRumblePhase = "APPROACH_EDGE"
			autoRumbleLastStateClock = now
		end
	end
end

function __PR_ensureAutoRumbleHeartbeat()
	if autoRumbleConn then
		return
	end
	autoRumbleConn = RunService.Heartbeat:Connect(function(dt)
		__PR_stepAutoRumbleHeartbeat(dt)
	end)
	table.insert(connections, autoRumbleConn)
end

function __PR_updateMovementAutomation(now, cam, snap)
	local myChar = localPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")

	local rootPart = (myRoot and myRoot:IsA("BasePart") and { myRoot } or { nil })[1]
	local humObj = (myHum and myHum.Health > 0 and { myHum } or { nil })[1]
	__PR_updateJesusWalk(rootPart, humObj, snap.liquidPools)
	__PR_updateThreatRadar(rootPart, now, snap)

	local rumbleOn = __PR_isFeatureActive("autoRumble")
	if rumbleOn then
		__PR_ensureAutoRumbleHeartbeat()
		return
	elseif autoRumbleConn then
		stopAutoRumbleCleanly()
	end

	local dodgeOn = __PR_isFeatureActive("dodge") and not __PR_isLocalPlayerPlayingAsMonster()
	local custardOn = __PR_isFeatureActive("autoCustard")
	local autoTargetOn = __PR_isFeatureActive("autoTarget")

	if not dodgeOn and not custardOn and not autoTargetOn then
		table.clear(latestLidarHits)
		__PR_clearLidarLasers()
		__PR_releaseAllMoveKeys()
		if autoTargetHighlight then
			autoTargetHighlight.Adornee = nil
			autoTargetHighlight.Enabled = false
		end
		return
	end

	if not rootPart or not humObj then
		__PR_releaseAllMoveKeys()
		return
	end

	if dodgeOn then
		local dodgeDir, hasThreat, dodgeTag, _, _ = __PR_computePlayerMonsterDodge(rootPart, humObj, now, snap)
		if hasThreat then
			__PR_applyWasdSteering(rootPart, humObj, dodgeDir, true)
			if autoTargetHighlight then
				autoTargetHighlight.Adornee = nil
				autoTargetHighlight.Enabled = false
			end
			statusLabel.Text = dodgeTag
			return
		end
	end

	if autoTargetOn then
		if not autoTargetModel or not autoTargetModel.Parent or not __PR_getLivingModelRoot(autoTargetModel) then
			autoTargetModel = __PR_selectBestAutoTarget(snap)
		end
		local targetRoot = (autoTargetModel and { (__PR_getLivingModelRoot(autoTargetModel)) } or { nil })[1]
		if not autoTargetHighlight then
			autoTargetHighlight = Instance.new("Highlight")
			autoTargetHighlight.Name = "RedemptionAutoTargetHighlight"
			autoTargetHighlight.FillColor = Color3.fromRGB(255, 165, 25)
			autoTargetHighlight.OutlineColor = Color3.fromRGB(255, 230, 90)
			autoTargetHighlight.FillTransparency = 0.45
			autoTargetHighlight.OutlineTransparency = 0
			autoTargetHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			autoTargetHighlight.Parent = screenGui
		end

		if autoTargetModel and targetRoot then
			autoTargetHighlight.Adornee = autoTargetModel
			autoTargetHighlight.Enabled = true

			if cam then
				local camPos = cam.CFrame.Position
				local aimPos = targetRoot.Position + Vector3.new(0, 0.75, 0)
				cam.CFrame = CFrame.lookAt(camPos, aimPos)
			end

			local dist = (targetRoot.Position - rootPart.Position).Magnitude
			local steerDir, _shouldSprint, modeTag = __PR_computeLidarSteering(rootPart, targetRoot, now, humObj, snap)
			__PR_applyWasdSteering(rootPart, humObj, steerDir, true, config.autoTargetSpeed)

			if dist <= config.autoAttackDist and (now - lastAutoAttackClock) >= config.autoAttackCooldown then
				lastAutoAttackClock = now
				__PR_triggerLeftClickAttack()
			end
			if dist <= config.autoKnockdownDist and (now - lastAutoAbilityClock) >= config.autoAbilityCooldown then
				lastAutoAbilityClock = now
				__PR_triggerAbilityKnockdown()
			end
			if dist <= config.autoSecondaryDist and (now - lastAutoSecondaryClock) >= config.autoSecondaryCooldown then
				lastAutoSecondaryClock = now
				__PR_triggerSecondaryAbility()
			end

			statusLabel.Text = string.format("%s [Z]: %s (%.0fm)", modeTag, autoTargetModel.Name, dist)
			return
		else
			autoTargetModel = nil
			autoTargetHighlight.Adornee = nil
			autoTargetHighlight.Enabled = false
		end
	elseif autoTargetHighlight then
		autoTargetHighlight.Adornee = nil
		autoTargetHighlight.Enabled = false
	end

	if custardOn then
		local cDir, hasCustard, cTag = __PR_computeAutoCustard(rootPart, now, snap)
		if hasCustard then
			__PR_applyWasdSteering(rootPart, humObj, cDir, true)
			statusLabel.Text = cTag
			return
		end
	end

	__PR_releaseAllMoveKeys()
end

-- Dynamic Look-At & Silent-Aim Hitbox
function __PR_updateDynamicHitbox(lookedTarget, now)
	local activeRoot = nil
	local lookEnabled = __PR_isFeatureActive("hitbox")
	local silentBoostActive = __PR_isFeatureActive("silentAim") and (now < silentAimUntil) and silentAimTargetModel ~= nil

	if silentBoostActive and silentAimTargetModel and silentAimTargetModel.Parent then
		local r = __PR_getLivingModelRoot(silentAimTargetModel)
		if r then
			activeRoot = r
		end
	elseif lookEnabled and lookedTarget and lookedTarget.root.Parent then
		activeRoot = lookedTarget.root
	end

	if activeRoot then
		if not modifiedRoots[activeRoot] then
			modifiedRoots[activeRoot] = {
				size = activeRoot.Size,
				transparency = activeRoot.Transparency,
				canCollide = activeRoot.CanCollide,
			}
		end
		pcall(function()
			activeRoot.CanCollide = false
			activeRoot.Size = Vector3.new(config.hitboxSize, config.hitboxSize, config.hitboxSize)
			activeRoot.Transparency = config.hitboxTransparency
		end)
	end

	for part, orig in pairs(modifiedRoots) do
		if part ~= activeRoot then
			if part and part.Parent then
				pcall(function()
					part.Size = orig.size
					part.Transparency = orig.transparency
					part.CanCollide = orig.canCollide
				end)
			end
			modifiedRoots[part] = nil
		end
	end
end

-- Red Whole-Body Highlight for Locked Aimbot Target
function __PR_updateAimbotHighlight(target)
	if not aimbotHighlight then
		aimbotHighlight = Instance.new("Highlight")
		aimbotHighlight.Name = "RedemptionAimbotHighlight"
		aimbotHighlight.FillColor = Color3.fromRGB(255, 35, 35)
		aimbotHighlight.OutlineColor = Color3.fromRGB(255, 110, 110)
		aimbotHighlight.FillTransparency = 0.35
		aimbotHighlight.OutlineTransparency = 0
		aimbotHighlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		aimbotHighlight.Parent = screenGui
	end

	if target and target.model and target.model.Parent then
		local hum = target.model:FindFirstChildOfClass("Humanoid")
		if not hum or hum.Health > 0 then
			aimbotHighlight.Adornee = target.model
			aimbotHighlight.Enabled = true
			return
		end
	end

	aimbotHighlight.Adornee = nil
	aimbotHighlight.Enabled = false
end

-- God-Tier Zero-Lag Deterministic Camera Lock
function __PR_executeGodAimbotLock(now)
	if destroyed or not __PR_isFeatureActive("aimbot") then
		lockedAimbotTarget = nil
		__PR_updateAimbotHighlight(nil)
		return
	end

	local cam = workspace.CurrentCamera
	if not cam then
		return
	end

	if not lockedAimbotTarget or not lockedAimbotTarget.model.Parent then
		lockedAimbotTarget = __PR_acquireBestAimbotTarget()
	else
		local hum = lockedAimbotTarget.model:FindFirstChildOfClass("Humanoid")
		local root = __PR_getLivingModelRoot(lockedAimbotTarget.model)
		if (hum and hum.Health <= 0) or not root then
			lockedAimbotTarget = __PR_acquireBestAimbotTarget()
		else
			lockedAimbotTarget.root = root
		end
	end

	if lockedAimbotTarget and lockedAimbotTarget.root and lockedAimbotTarget.root.Parent then
		local target = lockedAimbotTarget
		local vel, accel = __PR_updateSmoothedVelocity(target.id, target.root, now, target.model)
		local pingSec = __PR_getEstimatedPingSec()

		local headPart = target.model:FindFirstChild("Head")
		local basePoint = (headPart and headPart:IsA("BasePart")
			and { (target.root.Position:Lerp(headPart.Position, 0.45)) } or { (target.root.Position + Vector3.new(0, 0.65, 0)) })[1]
		local camPos = cam.CFrame.Position
		local distToTarget = (basePoint - camPos).Magnitude

		local leadPoint = basePoint
		if config.aimbotPredictMovement and vel.Magnitude > 0.5 then
			local leadT = math.clamp(config.aimbotLeadFactor + pingSec * 0.5, 0, 0.25)
			local disp = vel * leadT + accel * (0.5 * leadT * leadT)
			if disp.Magnitude > 14 then
				disp = disp.Unit * 14
			end
			leadPoint = basePoint + disp
		end

		if distToTarget < config.closeRangeGuardDist then
			local flatToTarget = Vector3.new(leadPoint.X - camPos.X, 0, leadPoint.Z - camPos.Z)
			local dir = (flatToTarget.Magnitude > 0.05 and { flatToTarget.Unit } or { Vector3.new(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z).Unit })[1]
			leadPoint = camPos + dir * config.closeRangeGuardDist + Vector3.new(0, leadPoint.Y - camPos.Y, 0)
		end

		cam.CFrame = CFrame.lookAt(camPos, leadPoint)
		__PR_updateAimbotHighlight(target)

		if not __PR_isFeatureActive("autoTarget") and not __PR_isFeatureActive("dodge") then
			statusLabel.Text = string.format("GOD LOCK [%s]: %s (%.0fm)", features.aimbot.keyCode.Name, target.name, distToTarget)
		end
	else
		__PR_updateAimbotHighlight(nil)
		if not __PR_isFeatureActive("autoTarget") and not __PR_isFeatureActive("dodge") then
			statusLabel.Text = "Aimbot: Scanning..."
		end
	end
end

RunService:BindToRenderStep("RedemptionGodAimbot", Enum.RenderPriority.Camera.Value + 10, function()
	if not destroyed and __PR_isFeatureActive("aimbot") then
		__PR_executeGodAimbotLock(os.clock())
	end
end)

-- ESP (Strictly Real Monsters & Players, parented cleanly to workspace so highlights/billboards always render)
function __PR_updateEsp(now, snap)
	local espOn = __PR_isFeatureActive("esp")
	if not espOn then
		if next(espObjects) ~= nil then
			__PR_clearAllEsp()
		end
		return
	end

	if (now - lastEspScanClock) < 0.15 then
		return
	end
	lastEspScanClock = now

	local desiredModels = {}

	if config.espPlayers then
		for _, plr in ipairs(Players:GetPlayers()) do
			do
				if plr == localPlayer then
					continue
				end
				local char = plr.Character
				if char and Players:GetPlayerFromCharacter(char) == plr then
					local hum = char:FindFirstChildOfClass("Humanoid")
					if hum and __PR_isRealMonsterModel(char, hum) then
						continue
					end
					local root = __PR_getLivingModelRoot(char)
					if root then
						desiredModels[char] = {
							label = "[PLR] " .. plr.Name,
							color = Color3.fromRGB(80, 220, 255),
							root = root,
						}
					end
				end
			end
		end
	end

	if config.espMonsters then
		for i = #snap.monsters, 1, -1 do
			do
				local entry = snap.monsters[i]
				local model = entry.model
				if not __PR_isRealMonsterModel(model, entry.hum) then
					table.remove(snap.monsters, i)
					continue
				end
				local root = __PR_findModelRootPart(model)
				if root and not desiredModels[model] then
					desiredModels[model] = {
						label = "[MON] " .. entry.name,
						color = Color3.fromRGB(255, 80, 80),
						root = root,
					}
				end
			end
		end
	end

	for model, objs in pairs(espObjects) do
		if not desiredModels[model] or not model.Parent then
			if objs.highlight and objs.highlight.Parent then
				objs.highlight:Destroy()
			end
			if objs.billboard and objs.billboard.Parent then
				objs.billboard:Destroy()
			end
			espObjects[model] = nil
		end
	end

	for model, info in pairs(desiredModels) do
		local entry = espObjects[model]
		if not entry then
			local hl = Instance.new("Highlight")
			hl.Name = "RedemptionEspHighlight"
			hl.Adornee = model
			hl.FillColor = info.color
			hl.OutlineColor = info.color
			hl.FillTransparency = 0.65
			hl.OutlineTransparency = 0
			hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			hl.Parent = model

			local bb = Instance.new("BillboardGui")
			bb.Name = "RedemptionEspTag"
			bb.Adornee = info.root
			bb.Size = UDim2.fromOffset(150, 24)
			bb.StudsOffset = Vector3.new(0, 3.5, 0)
			bb.AlwaysOnTop = true
			bb.Parent = info.root

			local txt = Instance.new("TextLabel")
			txt.Name = "TagText"
			txt.Size = UDim2.fromScale(1, 1)
			txt.BackgroundTransparency = 1
			txt.TextColor3 = info.color
			txt.TextStrokeTransparency = 0.2
			txt.Font = Enum.Font.GothamBold
			txt.TextSize = 12
			txt.Text = info.label
			txt.Parent = bb

			entry = { highlight = hl, billboard = bb }
			espObjects[model] = entry
		else
			entry.highlight.Adornee = model
			entry.highlight.FillColor = info.color
			entry.highlight.OutlineColor = info.color
			entry.billboard.Adornee = info.root
			entry.billboard.Parent = info.root
			local lbl = entry.billboard:FindFirstChild("TagText")
			if lbl and lbl:IsA("TextLabel") then
				lbl.Text = info.label
				lbl.TextColor3 = info.color
			end
		end
	end
end

-- Auto Doors
function __PR_updateAutoDoors(now)
	if not __PR_isFeatureActive("autoDoors") or (now - lastDoorTrigger) < config.doorCooldown then
		return
	end
	if (now - lastDoorScanClock) < 0.2 then
		return
	end
	lastDoorScanClock = now

	local char = localPlayer.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not hrp or not hrp:IsA("BasePart") then
		return
	end

	local myPos = hrp.Position
	for i = #cachedDoorParts, 1, -1 do
		do
			local doorPart = cachedDoorParts[i]
			if not doorPart or not doorPart.Parent then
				table.remove(cachedDoorParts, i)
				continue
			end
			if (doorPart.Position - myPos).Magnitude <= config.doorRadius then
				lastDoorTrigger = now
				__PR_tapKeybind(Enum.KeyCode.Q)
				break
			end
		end
	end
end

-- Ballistic + Ping + Velocity Lead Prediction
function __PR_computeKinematicsAndPrediction(
	target,
	originPos,
	now,
	dt
)
	local tracker = __PR_getOrCreateTracker(target.id, target.root.Position)
	local vel = __PR_updateSmoothedVelocity(target.id, target.root, now, target.model)
	local pingSec, pingMs = __PR_getEstimatedPingSec()
	local usePing = __PR_isFeatureActive("pingLead")

	local targetPos = target.root.Position
	local speed = vel.Magnitude
	local isMoving = speed > config.moveSpeedThreshold
	local distance = (targetPos - originPos).Magnitude

	local rawPredPos = targetPos
	local flightTime = distance / math.max(config.hookSpeed, 1)

	if isMoving and config.hookSpeed > 1 then
		local pingOffset = (usePing and { (vel * pingSec) } or { Vector3.zero })[1]
		local compPos = targetPos + pingOffset
		local toComp = compPos - originPos

		local a = vel:Dot(vel) - config.hookSpeed * config.hookSpeed
		local b = 2 * toComp:Dot(vel)
		local c = toComp:Dot(toComp)

		local t = nil
		if math.abs(a) < 1e-4 then
			if math.abs(b) > 1e-4 then
				local rt = -c / b
				if rt > 0 then
					t = rt
				end
			end
		else
			local disc = b * b - 4 * a * c
			if disc >= 0 then
				local sqrtDisc = math.sqrt(disc)
				local t1 = (-b - sqrtDisc) / (2 * a)
				local t2 = (-b + sqrtDisc) / (2 * a)
				if t1 > 0 and t2 > 0 then
					t = math.min(t1, t2)
				elseif t1 > 0 then
					t = t1
				elseif t2 > 0 then
					t = t2
				end
			end
		end

		flightTime = math.clamp((t and { t } or { (toComp.Magnitude / config.hookSpeed) })[1], 0, config.maxLeadTime)
		local totalLead = math.clamp(flightTime + ((usePing and { pingSec } or { 0 })[1]), 0, config.maxLeadTime)

		local leadOffset = vel * (totalLead * config.leadScale)
		if leadOffset.Magnitude > config.maxLeadDistance then
			leadOffset = leadOffset.Unit * config.maxLeadDistance
		end

		rawPredPos = targetPos + leadOffset

		local fromOrigin = rawPredPos - originPos
		if fromOrigin.Magnitude > config.maxRange then
			rawPredPos = originPos + fromOrigin.Unit * config.maxRange
		end
	end

	if not tracker.hasPred then
		tracker.hasPred = true
		tracker.smoothPredPos = rawPredPos
	else
		local predAlpha = 1 - math.exp(-26 * math.clamp(dt, 1 / 240, 0.1))
		tracker.smoothPredPos = tracker.smoothPredPos:Lerp(rawPredPos, predAlpha)
	end

	return {
		distance = distance,
		speed = speed,
		pingMs = pingMs,
		isMoving = isMoving,
		exactPredPos = rawPredPos,
		predictedPos = tracker.smoothPredPos,
		timeToImpact = flightTime,
	}
end

-- Silent Aim Redirects Toward Predicted Position
task.spawn(function()
	local remotes = ReplicatedStorage:FindFirstChild("Remotes") or ReplicatedStorage:WaitForChild("Remotes", 10)
	local abilityRemote = remotes and remotes:FindFirstChild("sendAbility")
	local hookmm = __PR_getExecGlobal("hookmetamethod")
	local getncm = __PR_getExecGlobal("getnamecallmethod")
	if abilityRemote and abilityRemote:IsA("RemoteEvent") and type(hookmm) == "function" and type(getncm) == "function" then
		local oldNamecall
		oldNamecall = hookmm(game, "__namecall", function(self, ...)
			if not destroyed and self == abilityRemote and getncm() == "FireServer" then
				__PR_triggerAbilitySpeedWindow(config.abilitySpeedDuration)
			end
			if not destroyed and self == abilityRemote and getncm() == "FireServer" and __PR_isFeatureActive("silentAim") and latestExactPredPos then
				local args = { ... }
				local predGoal = latestExactPredPos
				if typeof(args[1]) == "CFrame" then
					local origCf = args[1]
					local delta = predGoal - origCf.Position
					if delta.Magnitude > 1e-4 then
						args[1] = CFrame.lookAt(origCf.Position, predGoal)
					end
					if latestSilentAimTarget then
						silentAimTargetModel = latestSilentAimTarget
						silentAimUntil = os.clock() + config.silentAimBoostDuration
					end
					return oldNamecall(self, table.unpack(args))
				elseif typeof(args[1]) == "Vector3" then
					args[1] = predGoal
					if latestSilentAimTarget then
						silentAimTargetModel = latestSilentAimTarget
						silentAimUntil = os.clock() + config.silentAimBoostDuration
					end
					return oldNamecall(self, table.unpack(args))
				end
			end
			return oldNamecall(self, ...)
		end)
	end
end)

table.insert(connections, GuiService.MenuOpened:Connect(function()
	if not destroyed and not minimized then
		__PR_setCursorUnlocked(true)
	end
end))

local fpsAccumTime = 0
local fpsFrameCount = 0
local displayedFps = 60

table.insert(connections, RunService.RenderStepped:Connect(function(dt)
	if destroyed then
		return
	end

	fpsAccumTime = fpsAccumTime + dt
	fpsFrameCount = fpsFrameCount + 1
	if fpsAccumTime >= 0.5 then
		displayedFps = math.clamp(math.round(fpsFrameCount / fpsAccumTime), 1, 240)
		fpsAccumTime = 0
		fpsFrameCount = 0
	end

	if cursorUnlocked and not minimized and UserInputService.KeyboardEnabled then
		pcall(function()
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			UserInputService.MouseIconEnabled = true
		end)
	end

	local now = os.clock()
	local snap = __PR_scanWholeMapOnce(now)
	__PR_refreshStunsCounterHud()
	__PR_enforceLocalSpeedAndStunGuard(now)
	__PR_updateStickyShield(dt, now)
	__PR_updateEsp(now, snap)
	__PR_updateAutoDoors(now)

	local cam = workspace.CurrentCamera
	local myChar = localPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	local localPos = (myRoot and myRoot:IsA("BasePart") and { myRoot.Position } or { ((cam and { cam.CFrame.Position } or { Vector3.zero })[1]) })[1]
	if activeAutoMoveDir and myHum and myHum.Health > 0 and (__PR_isFeatureActive("dodge") or __PR_isFeatureActive("autoCustard") or __PR_isFeatureActive("autoTarget")) then
		myHum:Move(activeAutoMoveDir, false)
	end

	local aimbotOn = __PR_isFeatureActive("aimbot")
	local circleOn = __PR_isFeatureActive("fovCircle") or aimbotOn or __PR_isFeatureActive("silentAim")
	local activeRadius = (aimbotOn and { config.aimbotFovPx } or { config.fovRadiusPx })[1]
	fovCircle.Visible = circleOn
	fovCircle.Size = UDim2.fromOffset(activeRadius * 2, activeRadius * 2)

	__PR_updateMovementAutomation(now, cam, snap)
	__PR_executeGodAimbotLock(now)

	local bestTarget = __PR_getBestTargetInFov(config.fovRadiusPx, true)
	__PR_updateDynamicHitbox(bestTarget, now)

	if bestTarget and cam then
		local pred = __PR_computeKinematicsAndPrediction(bestTarget, localPos, now, dt)
		latestExactPredPos = pred.exactPredPos
		latestSilentAimTarget = bestTarget.model

		circleStroke.Color = Color3.fromRGB(80, 255, 130)
		lockMarker.Visible = __PR_isFeatureActive("fovCircle")
		lockMarker.Position = UDim2.fromOffset(bestTarget.screenPos.X, bestTarget.screenPos.Y)

		local predScreen, predOnScreen = cam:WorldToViewportPoint(pred.predictedPos)
		if __PR_isFeatureActive("leadMarker") and predOnScreen and predScreen.Z > 0 then
			predMarker.Visible = true
			predMarker.Position = UDim2.fromOffset(predScreen.X, predScreen.Y)
		else
			predMarker.Visible = false
		end

		telemetryLabel.Text = string.format(
			"FPS:%d | %.0fm | %.0fs/s | %dms",
			displayedFps,
			pred.distance,
			pred.speed,
			pred.pingMs
		)
		if not aimbotOn and not __PR_isFeatureActive("autoTarget") and not __PR_isFeatureActive("dodge") then
			statusLabel.Text = "Target: " .. bestTarget.name
		end
	else
		latestExactPredPos = nil
		latestSilentAimTarget = nil
		lockMarker.Visible = false
		predMarker.Visible = false
		telemetryLabel.Text = string.format("FPS:%d | Dist:-- | Spd:--", displayedFps)
		circleStroke.Color = Color3.fromRGB(255, 255, 255)
		if not aimbotOn and not __PR_isFeatureActive("autoTarget") and not __PR_isFeatureActive("dodge") then
			statusLabel.Text = "Target: None in FOV"
		end
	end
end))

table.insert(connections, UserInputService.InputBegan:Connect(function(input, _gameProcessed)
	if destroyed then
		return
	end

	if activeKeybindRef and input.UserInputType == Enum.UserInputType.Keyboard then
		local ref = activeKeybindRef
		activeKeybindRef = nil
		ref.feature.listeningKey = false
		if input.KeyCode ~= Enum.KeyCode.Escape then
			ref.feature.keyCode = input.KeyCode
		end
		__PR_styleFeatureButton(ref.modeBtn, ref.bindBtn, ref.label, ref.feature)
		__PR_refreshAllFeatureButtons()
		return
	end

	if input.KeyCode == config.shutdownKey then
		__PR_shutdownScript()
		return
	end

	if input.KeyCode == config.minimizeKey then
		setMinimized(not minimized)
		return
	end

	if input.KeyCode == Enum.KeyCode.Escape and not minimized then
		__PR_setCursorUnlocked(not cursorUnlocked)
		return
	end

	if input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end

	local anyUpdated = false
	for keyName, f in pairs(features) do
		if input.KeyCode == f.keyCode then
			local wasActive = __PR_isFeatureActive(keyName)
			if MODES[f.modeIndex] == "ALWAYS" then
				f.modeIndex = 2
				f.keyActive = false
			elseif MODES[f.modeIndex] == "OFF" then
				f.modeIndex = 2
				f.keyActive = true
			else
				f.keyActive = not f.keyActive
			end
			anyUpdated = true
			__PR_applyFeatureSideEffects(keyName)
			if keyName == "aimbot" and __PR_isFeatureActive("aimbot") then
				lockedAimbotTarget = __PR_acquireBestAimbotTarget()
				__PR_executeGodAimbotLock(os.clock())
			elseif keyName == "autoTarget" and __PR_isFeatureActive("autoTarget") then
				autoTargetModel = __PR_selectBestAutoTarget(__PR_scanWholeMapOnce(os.clock()))
			elseif keyName == "autoRumble" then
				if __PR_isFeatureActive("autoRumble") then
					__PR_ensureAutoRumbleHeartbeat()
				else
					stopAutoRumbleCleanly()
				end
			elseif keyName == "dodge" and not __PR_isFeatureActive("dodge") then
				__PR_releaseAllMoveKeys()
			elseif keyName == "jesusWalk" and not __PR_isFeatureActive("jesusWalk") then
				__PR_destroyJesusPlatform()
			end
			local nowActive = __PR_isFeatureActive(keyName)
			if nowActive ~= wasActive then
				__PR_showFeatureWarning(f.label, nowActive)
			end
		end
	end

	if input.KeyCode == config.hookKey or input.KeyCode == config.secondaryAbilityKey then
		__PR_triggerAbilitySpeedWindow(config.abilitySpeedDuration)
	end

	if anyUpdated then
		__PR_refreshAllFeatureButtons()
	end
end))

table.insert(connections, Players.PlayerRemoving:Connect(function(plr)
	trackers["PLR_" .. tostring(plr.UserId)] = nil
	if lockedAimbotTarget and lockedAimbotTarget.model == plr.Character then
		lockedAimbotTarget = nil
		__PR_updateAimbotHighlight(nil)
	end
	if autoTargetModel == plr.Character then
		autoTargetModel = nil
		table.clear(latestLidarHits)
		__PR_clearLidarLasers()
		__PR_releaseAllMoveKeys()
	end
end))
