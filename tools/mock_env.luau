--!strict
--[[
  Mock Roblox environment for running Fluent2 outside Roblox (luau CLI).
  Provides: typeof override, Instance, Enum, Color3, UDim/UDim2, Vector2,
  game/services, task, TweenInfo/TweenService, ColorSequence, workspace, warn.
]]

------------------------------------------------------------------ typeof --
local real_typeof = typeof
local mockInstanceMarker = "__mockInstance"

local function isMockInstance(v: any): boolean
	return type(v) == "table" and rawget(v, mockInstanceMarker) == true
end

typeof = function(v: any): string
	if isMockInstance(v) then
		return "Instance"
	end
	return real_typeof(v)
end

------------------------------------------------------------------- warn --
warn = function(...)
	local parts = {}
	for i = 1, select("#", ...) do
		table.insert(parts, tostring(select(i, ...)))
	end
	print("[warn] " .. table.concat(parts, " "))
end

------------------------------------------------------------------ Enum --
Enum = setmetatable({}, {
	__index = function(t: any, k: any)
		local sub = setmetatable({}, {
			__index = function(t2: any, k2: any)
				local item = { Name = tostring(k2), EnumType = tostring(k) }
				rawset(t2, k2, item)
				return item
			end,
		})
		rawset(t, k, sub)
		return sub
	end,
})

---------------------------------------------------------------- Color3 --
local Color3MT = {}
Color3MT.__index = Color3MT
Color3MT.__eq = function(a: any, b: any)
	return a.R == b.R and a.G == b.G and a.B == b.B
end

Color3 = {}
function Color3.new(r: number?, g: number?, b: number?)
	return setmetatable({ R = r or 0, G = g or 0, B = b or 0 }, Color3MT)
end
function Color3.fromRGB(r: number, g: number, b: number)
	return Color3.new(r / 255, g / 255, b / 255)
end
function Color3.fromHSV(h: number, s: number, v: number)
	-- approximate HSV->RGB
	local i = math.floor(h * 6) % 6
	local f = h * 6 - math.floor(h * 6)
	local p, q, t = v * (1 - s), v * (1 - f * s), v * (1 - (1 - f) * s)
	local r, g, b
	if i == 0 then r, g, b = v, t, p
	elseif i == 1 then r, g, b = q, v, p
	elseif i == 2 then r, g, b = p, v, t
	elseif i == 3 then r, g, b = p, q, v
	elseif i == 4 then r, g, b = t, p, v
	else r, g, b = v, p, q end
	return Color3.new(r, g, b)
end
function Color3.fromHex(hex: string)
	local h = hex:gsub("#", "")
	local r = tonumber(h:sub(1, 2), 16) or 0
	local g = tonumber(h:sub(3, 4), 16) or 0
	local b = tonumber(h:sub(5, 6), 16) or 0
	return Color3.new(r / 255, g / 255, b / 255)
end

------------------------------------------------------------------ UDim --
UDim = {}
function UDim.new(scale: number?, offset: number?)
	return { Scale = scale or 0, Offset = offset or 0 }
end

----------------------------------------------------------------- UDim2 --
UDim2 = {}
function UDim2.new(xs: number?, xo: number?, ys: number?, yo: number?)
	return { X = UDim.new(xs, xo), Y = UDim.new(ys, yo) }
end
function UDim2.fromOffset(x: number, y: number?)
	return UDim2.new(0, x, 0, y or x)
end
function UDim2.fromScale(x: number, y: number?)
	return UDim2.new(x, 0, y or x, 0)
end

-------------------------------------------------------------- Vector2 --
Vector2 = {}
function Vector2.new(x: number?, y: number?)
	return { X = x or 0, Y = y or 0 }
end
Vector2.zero = Vector2.new(0, 0)

-------------------------------------------------------- ColorSequence --
ColorSequenceKeypoint = {}
function ColorSequenceKeypoint.new(time: number, color: any)
	return { Time = time, Color = color }
end
ColorSequence = {}
function ColorSequence.new(keypoints: any)
	return { Keypoints = keypoints }
end

----------------------------------------------------------- TweenInfo --
TweenInfo = {}
function TweenInfo.new(time: number?, style: any?, direction: any?, repeatCount: number?, reverses: boolean?, delayTime: number?)
	return {
		Time = time or 1,
		EasingStyle = style,
		EasingDirection = direction,
		RepeatCount = repeatCount or 0,
		Reverses = reverses or false,
		DelayTime = delayTime or 0,
	}
end

--------------------------------------------------------------- Signal --
local Signal = {}
Signal.__index = Signal

function Signal.new(name: string?)
	local self = setmetatable({}, Signal)
	self._handlers = {}
	self._name = name or "Signal"
	return self
end

function Signal:Connect(fn: (...any) -> ())
	local handlers = self._handlers
	local conn = { Connected = true, _fn = fn }
	function conn.Disconnect(c: any)
		if not c.Connected then
			return
		end
		c.Connected = false
		for i, h in ipairs(handlers) do
			if h == c then
				table.remove(handlers, i)
				break
			end
		end
	end
	table.insert(handlers, conn)
	return conn
end

function Signal:Fire(...)
	-- iterate over a copy so handlers may disconnect during fire
	local snapshot = {}
	for i, c in ipairs(self._handlers) do
		snapshot[i] = c
	end
	for _, c in ipairs(snapshot) do
		if c.Connected then
			local ok, err = pcall(c._fn, ...)
			if not ok then
				warn("[Signal " .. self._name .. "] handler error: " .. tostring(err))
			end
		end
	end
end

--------------------------------------------------- class hierarchy for IsA --
local CLASS_PARENTS: { [string]: { string } } = {
	Instance = {},
	GuiObject = { "Instance" },
	Frame = { "GuiObject" },
	TextLabel = { "GuiObject" },
	TextButton = { "GuiObject" },
	TextBox = { "GuiObject" },
	ImageLabel = { "GuiObject" },
	ImageButton = { "GuiObject" },
	ScrollingFrame = { "GuiObject" },
	ScreenGui = { "Instance" },
	LayerCollector = { "Instance" },
	BillboardGui = { "Instance" },
	UICorner = { "Instance" },
	UIStroke = { "Instance" },
	UIListLayout = { "Instance" },
	UIPadding = { "Instance" },
	UIScale = { "Instance" },
	UIGradient = { "Instance" },
	UISizeConstraint = { "Instance" },
	UIAspectRatioConstraint = { "Instance" },
	Folder = { "Instance" },
}

local function classIsA(className: string, target: string): boolean
	if className == target then
		return true
	end
	local parents = CLASS_PARENTS[className]
	if not parents then
		return target == "Instance"
	end
	for _, p in ipairs(parents) do
		if classIsA(p, target) then
			return true
		end
	end
	return false
end

------------------------------------------------------------- Instance --
-- Event names that become Signals on demand
local EVENT_NAMES: { [string]: boolean } = {
	MouseButton1Click = true,
	MouseButton1Down = true,
	MouseButton1Up = true,
	MouseButton2Click = true,
	MouseEnter = true,
	MouseLeave = true,
	InputBegan = true,
	InputEnded = true,
	InputChanged = true,
	Focused = true,
	FocusLost = true,
	Activated = true,
	Changed = true,
	Destroying = true,
}

local function defaultProps(className: string): { [string]: any }
	local props: { [string]: any } = {
		Name = className,
		AbsoluteSize = Vector2.new(100, 20),
		AbsolutePosition = Vector2.new(0, 0),
		ZIndex = 1,
		LayoutOrder = 0,
		Visible = true,
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.new(1, 1, 1),
		BorderSizePixel = 0,
		Rotation = 0,
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.new(0, 0, 0, 0),
		Size = UDim2.new(0, 100, 0, 100),
	}
	if className == "TextLabel" or className == "TextButton" or className == "TextBox" then
		props.Text = ""
		props.TextColor3 = Color3.new(0, 0, 0)
		props.TextTransparency = 0
		props.TextSize = 14
		props.Font = Enum.Font.SourceSans
		props.LineHeight = 1
		props.RichText = false
		props.TextWrapped = false
		props.TextXAlignment = Enum.TextXAlignment.Left
		props.TextYAlignment = Enum.TextYAlignment.Center
		props.TextTruncate = Enum.TextTruncate.None
	end
	if className == "TextButton" then
		props.AutoButtonColor = true
		props.Active = true
	end
	if className == "TextBox" then
		props.PlaceholderText = ""
		props.PlaceholderColor3 = Color3.new(0.5, 0.5, 0.5)
		props.ClearTextOnFocus = true
		props.TextEditable = true
		props.MultiLine = false
	end
	if className == "ImageLabel" then
		props.Image = ""
		props.ScaleType = Enum.ScaleType.Stretch
		props.ImageColor3 = Color3.new(1, 1, 1)
		props.ImageTransparency = 0
		props.ImageRectOffset = Vector2.new(0, 0)
		props.ImageRectSize = Vector2.new(0, 0)
	end
	if className == "ScreenGui" then
		props.ResetOnSpawn = true
		props.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		props.DisplayOrder = 0
		props.IgnoreGuiInset = false
	end
	if className == "UIStroke" then
		props.Color = Color3.new(1, 1, 1)
		props.Thickness = 1
		props.Transparency = 0
		props.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	end
	if className == "UICorner" then
		props.CornerRadius = UDim.new(0, 8)
	end
	if className == "UIListLayout" then
		props.FillDirection = Enum.FillDirection.Vertical
		props.SortOrder = Enum.SortOrder.LayoutOrder
		props.Padding = UDim.new(0, 0)
		props.HorizontalAlignment = Enum.HorizontalAlignment.Left
		props.VerticalAlignment = Enum.VerticalAlignment.Top
		props.Wraps = false
	end
	if className == "UIPadding" then
		props.PaddingTop = UDim.new(0, 0)
		props.PaddingBottom = UDim.new(0, 0)
		props.PaddingLeft = UDim.new(0, 0)
		props.PaddingRight = UDim.new(0, 0)
	end
	if className == "UIScale" then
		props.Scale = 1
	end
	if className == "UIGradient" then
		props.Color = ColorSequence.new({})
		props.Transparency = nil
		props.Rotation = 0
		props.Offset = Vector2.new(0, 0)
		props.Enabled = true
	end
	if className == "ScrollingFrame" then
		props.CanvasPosition = Vector2.new(0, 0)
		props.CanvasSize = UDim2.new(0, 0, 0, 0)
		props.ScrollBarThickness = 6
		props.ScrollingEnabled = true
	end
	return props
end

local InstanceMT: any

local function removeFromParent(inst: any)
	local parent = rawget(inst, "_parent")
	if parent then
		local children = rawget(parent, "_children")
		if children then
			for i, c in ipairs(children) do
				if c == inst then
					table.remove(children, i)
					break
				end
			end
		end
		rawset(inst, "_parent", nil)
	end
end

local function destroyRecursive(inst: any)
	removeFromParent(inst)
	rawset(inst, "_destroyed", true)
	-- disconnect all signals
	for _, sig in pairs(rawget(inst, "_signals") or {}) do
		if real_typeof(sig) == "table" and sig.Clear then
			sig:Clear()
		end
	end
	local children = rawget(inst, "_children")
	if children then
		for _, child in ipairs(table.clone(children)) do
			destroyRecursive(child)
		end
	end
end

local function collectDescendants(inst: any, out: { any })
	local children = rawget(inst, "_children") or {}
	for _, c in ipairs(children) do
		table.insert(out, c)
		collectDescendants(c, out)
	end
	return out
end

InstanceMT = {
	__index = function(self: any, key: any)
		-- methods
		local methods = rawget(self, "_methods")
		if methods and methods[key] ~= nil then
			return methods[key]
		end
		-- internal fields
		if key == "_props" or key == "_signals" or key == "_children" or key == "_parent"
			or key == "_methods" or key == "_destroyed" or key == "_attrs" or key == "_class"
			or key == mockInstanceMarker then
			return rawget(self, key)
		end
		-- Parent special
		if key == "Parent" then
			return rawget(self, "_parent")
		end
		if key == "ClassName" then
			return rawget(self, "_class")
		end
		-- events (lazy signals)
		if EVENT_NAMES[key] then
			local signals = rawget(self, "_signals")
			local sig = signals[key]
			if not sig then
				sig = Signal.new(rawget(self, "_class") .. "." .. tostring(key))
				signals[key] = sig
			end
			return sig
		end
		-- properties
		local props = rawget(self, "_props")
		return props[key]
	end,

	__newindex = function(self: any, key: any, value: any)
		if key == "Parent" then
			local old = rawget(self, "_parent")
			if old == value then
				return
			end
			removeFromParent(self)
			if value ~= nil then
				if not isMockInstance(value) then
					error("Parent must be an Instance, got " .. real_typeof(value), 2)
				end
				if rawget(value, "_destroyed") then
					error("Cannot parent to a destroyed Instance", 2)
				end
				rawset(self, "_parent", value)
				table.insert(rawget(value, "_children"), self)
				-- fire child-added? not needed
			end
			return
		end
		if key == "Name" or key == "ClassName" then
			-- Name is a normal prop; ClassName is read-only-ish
		end
		local props = rawget(self, "_props")
		local old = props[key]
		props[key] = value
		-- property changed signal
		local signals = rawget(self, "_signals")
		local pss = signals["__prop_" .. tostring(key)]
		if pss then
			pss:Fire(value, old)
		end
		-- also generic Changed
		local changed = signals["Changed"]
		if changed then
			changed:Fire(key, value, old)
		end
	end,
}

local instanceMethods: { [string]: any } = {}

function instanceMethods.GetChildren(self: any): { any }
	return table.clone(rawget(self, "_children"))
end

function instanceMethods.GetDescendants(self: any): { any }
	return collectDescendants(self, {})
end

function instanceMethods.FindFirstChild(self: any, name: string, recursive: boolean?): any?
	for _, c in ipairs(rawget(self, "_children")) do
		if c.Name == name then
			return c
		end
	end
	if recursive then
		for _, c in ipairs(rawget(self, "_children")) do
			local found = c:FindFirstChild(name, true)
			if found then
				return found
			end
		end
	end
	return nil
end

function instanceMethods.WaitForChild(self: any, name: string, timeout: number?): any?
	local found = self:FindFirstChild(name)
	if found then
		return found
	end
	-- no real wait in mock; return nil after a short spin
	local deadline = os.clock() + (timeout or 5)
	while os.clock() < deadline do
		found = self:FindFirstChild(name)
		if found then
			return found
		end
		-- busy-wait tiny
	end
	error("WaitForChild timeout: " .. name)
end

function instanceMethods.FindFirstChildOfClass(self: any, className: string): any?
	for _, c in ipairs(rawget(self, "_children")) do
		if c.ClassName == className then
			return c
		end
	end
	return nil
end

function instanceMethods.IsA(self: any, target: string): boolean
	local className = rawget(self, "_class")
	if className == target then
		return true
	end
	if target == "Instance" then
		return true
	end
	if target == "GuiObject" and CLASS_PARENTS[className] then
		-- check ancestry
	end
	return classIsA(className, target)
end

function instanceMethods.Destroy(self: any)
	if rawget(self, "_destroyed") then
		return
	end
	local signals = rawget(self, "_signals")
	local destroying = signals["Destroying"]
	if destroying then
		destroying:Fire()
	end
	destroyRecursive(self)
end

function instanceMethods.Clone(self: any)
	local className = rawget(self, "_class")
	local copy = Instance.new(className)
	local props = rawget(self, "_props")
	for k, v in pairs(props) do
		(copy :: any)[k] = v
	end
	local attrs = rawget(self, "_attrs")
	for k, v in pairs(attrs) do
		copy:SetAttribute(k, v)
	end
	for _, child in ipairs(rawget(self, "_children")) do
		child:Clone().Parent = copy
	end
	return copy
end

function instanceMethods.GetPropertyChangedSignal(self: any, propName: string)
	local signals = rawget(self, "_signals")
	local key = "__prop_" .. tostring(propName)
	local sig = signals[key]
	if not sig then
		sig = Signal.new(rawget(self, "_class") .. "." .. propName)
		signals[key] = sig
	end
	return sig
end

function instanceMethods.SetAttribute(self: any, name: string, value: any)
	local attrs = rawget(self, "_attrs")
	attrs[name] = value
end

function instanceMethods.GetAttribute(self: any, name: string): any?
	return rawget(self, "_attrs")[name]
end

function instanceMethods.GetAttributes(self: any): { [string]: any }
	return table.clone(rawget(self, "_attrs"))
end

function instanceMethods.ClearAllChildren(self: any)
	for _, child in ipairs(table.clone(rawget(self, "_children"))) do
		child:Destroy()
	end
end

function instanceMethods.CaptureFocus(self: any)
	-- fire Focused
	local signals = rawget(self, "_signals")
	local focused = signals["Focused"]
	if not focused then
		focused = Signal.new("Focused")
		signals["Focused"] = focused
	end
	focused:Fire()
end

function instanceMethods.ReleaseFocus(self: any)
	local signals = rawget(self, "_signals")
	local lost = signals["FocusLost"]
	if not lost then
		lost = Signal.new("FocusLost")
		signals["FocusLost"] = lost
	end
	lost:Fire(false)
end

local mockInstanceCount = 0

Instance = {}
function Instance.new(className: string): any
	if type(className) ~= "string" then
		error("Instance.new: className must be a string", 2)
	end
	local self = setmetatable({}, InstanceMT)
	rawset(self, mockInstanceMarker, true)
	rawset(self, "_class", className)
	rawset(self, "_props", defaultProps(className))
	rawset(self, "_children", {})
	rawset(self, "_parent", nil)
	rawset(self, "_signals", {})
	rawset(self, "_attrs", {})
	rawset(self, "_destroyed", false)
	rawset(self, "_methods", instanceMethods)
	mockInstanceCount += 1
	return self
end

function Instance.fromExisting(orig: any): any
	return orig:Clone()
end

--------------------------------------------------------------- task --
-- Queue-based task scheduler: defer/delay enqueue; flush runs them.
local taskQueue: { { fn: (...any) -> (), args: { any } } } = {}

local function enqueue(fn: (...any) -> (), delaySeconds: number?, ...)
	local args = { ... }
	table.insert(taskQueue, { fn = fn, args = args })
end

task = {
	defer = function(fn: (...any) -> (), ...)
		enqueue(fn, nil, ...)
	end,
	delay = function(_t: number, fn: (...any) -> (), ...)
		enqueue(fn, _t, ...)
	end,
	spawn = function(fn: (...any) -> (), ...)
		local args = { ... }
		local co = coroutine.create(fn)
		local ok, err = coroutine.resume(co, table.unpack(args, 1, select("#", ...)))
		if not ok then
			warn("[task.spawn] " .. tostring(err))
		end
	end,
	wait = function(_t: number?)
		return 0
	end,
	cancel = function(_co: any)
		-- no-op
	end,
}

-- Exposed for tests: run all queued deferred/delayed work
function __flushTasks(maxPasses: number?): number
	local passes = 0
	local limit = maxPasses or 10
	while #taskQueue > 0 and passes < limit do
		passes += 1
		local batch = taskQueue
		taskQueue = {}
		for _, job in ipairs(batch) do
			local ok, err = pcall(job.fn, table.unpack(job.args, 1, #job.args))
			if not ok then
				warn("[task] deferred error: " .. tostring(err))
			end
		end
	end
	return passes
end

function __taskQueueLength(): number
	return #taskQueue
end

---------------------------------------------------------------- game --
local RunService = {
	Heartbeat = Signal.new("RunService.Heartbeat"),
	Stepped = Signal.new("RunService.Stepped"),
	RenderStepped = Signal.new("RunService.RenderStepped"),
	IsRunning = true,
}

local UserInputService = {
	InputBegan = Signal.new("UIS.InputBegan"),
	InputEnded = Signal.new("UIS.InputEnded"),
	InputChanged = Signal.new("UIS.InputChanged"),
}

local TweenService = {
	Create = function(_self: any, inst: any, info: any, goal: any)
		local tween = {
			Instance = inst,
			TweenInfo = info,
			Completed = Signal.new("Tween.Completed"),
			Play = function(self: any)
				for k, v in pairs(goal) do
					(inst :: any)[k] = v
				end
				self.Completed:Fire(Enum.PlaybackState.Completed)
			end,
			Pause = function() end,
			Cancel = function() end,
			IsPlaying = false,
		}
		return tween
	end,
}

local TextService = {
	GetTextSize = function(_self: any, text: string, fontSize: number, _font: any, frameSize: any)
		-- rough approximation: 0.55 * fontSize per char, respect frame width
		local w = #text * fontSize * 0.55
		local maxW = if frameSize then frameSize.X else 10000
		local lines = math.max(1, math.ceil(w / math.max(maxW, 1)))
		local h = lines * fontSize * 1.2
		return Vector2.new(math.min(w, maxW), h)
	end,
}

local services: { [string]: any } = {
	RunService = RunService,
	UserInputService = UserInputService,
	TweenService = TweenService,
	TextService = TextService,
	Players = {
		LocalPlayer = nil,
		GetPlayers = function()
			return {}
		end,
	},
}

game = {
	GetService = function(_self: any, name: string): any
		local s = services[name]
		if not s then
			-- auto-create empty service
			s = {}
			services[name] = s
		end
		return s
	end,
	Workspace = nil,
}

workspace = {
	CurrentCamera = {
		ViewportSize = Vector2.new(1920, 1080),
		CFrame = nil,
	},
}

---------------------------------------------------------------- tick --
-- tick() / time() not present in luau CLI? provide fallbacks
if tick == nil then
	tick = os.clock
end
if time == nil then
	time = os.clock
end
if elapsed == nil then
	elapsed = os.clock
end

-- expose Signal for tests if needed
__Signal = Signal

return true
