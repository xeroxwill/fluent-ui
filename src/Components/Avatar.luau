--!strict
--[[
  Fluent2 Avatar — 24/28/32/40/48/64/96/120 px.
  initials fallback from name, status presence badge, optional image,
  ring (GroupAvatar).
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Avatar = {}
Avatar.__index = Avatar

local SIZES = { ["extra-small"] = 24, small = 28, medium = 32, large = 40, ["extra-large"] = 48, jumbo = 64, huge = 96, giant = 120 }
local FONT = { [24] = 12, [28] = 12, [32] = 14, [40] = 14, [48] = 16, [64] = 20, [96] = 28, [120] = 40 }

local PRESENCE_COLOR: { [string]: string } = {
	available = "colorPaletteGreenForeground3",
	busy = "colorPaletteRedForeground3",
	dnd = "colorPaletteRedForeground3",
	away = "colorPaletteDarkOrangeForeground3",
	offline = "colorNeutralForeground3",
}

local function initialsOf(name: string): string
	-- take up to 2 first letters of words
	local parts = string.split(name, " ")
	local out = ""
	for _, p in ipairs(parts) do
		if p ~= "" then
			out ..= string.upper(string.sub(p, 1, 1))
			if #out >= 2 then
				break
			end
		end
	end
	if out == "" then
		out = "?"
	end
	return out
end

function Avatar.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Avatar)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local size: string = props.size or "medium"
	local px = props.px or SIZES[size] or 32
	local name: string = props.name or props.personaName or props.initials or ""
	local initials: string = props.initials or initialsOf(name)
	local status: string? = props.status -- available|busy|dnd|away|offline
	local ring: boolean = props.ring == true

	local root = Instance.new("Frame")
	root.Name = props.name or "Avatar"
	root.BorderSizePixel = 0
	root.Size = UDim2.fromOffset(px, px)
	Util.corner(root, 9999)
	Util.applyBg(root, ctx.theme, if props.bg then props.bg else "colorPaletteBlueBackground2")

	if props.imageId then
		local img = Instance.new("ImageLabel")
		img.Name = "Image"
		img.BackgroundTransparency = 1
		img.BorderSizePixel = 0
		img.Image = if type(props.imageId) == "number" then "rbxassetid://" .. tostring(props.imageId) else tostring(props.imageId)
		img.ScaleType = Enum.ScaleType.Crop
		img.Size = UDim2.fromScale(1, 1)
		img.Parent = root
		self.Image = img
	end

	local label = Instance.new("TextLabel")
	label.Name = "Initials"
	label.BackgroundTransparency = 1
	label.BorderSizePixel = 0
	label.Text = initials
	label.Font = Theme.fontForWeight(400)
	label.TextSize = FONT[px] or 14
	label.LineHeight = (FONT[px] or 14) + 2 / (FONT[px] or 14)
	label.TextXAlignment = Enum.TextXAlignment.Center
	label.TextYAlignment = Enum.TextYAlignment.Center
	label.Size = UDim2.fromScale(1, 1)
	if not props.imageId then
		Util.applyText(label, ctx.theme, props.initialsColor or "colorPaletteBlueForeground2")
	else
		label.Visible = false
	end
	label.Parent = root
	self.InitialsLabel = label

	if ring then
		local stroke = Util.stroke(root, { name = "Ring", thickness = 2 })
		Util.applyStrokeColor(stroke, ctx.theme, "colorNeutralStroke2")
		self.Ring = stroke
	end

	-- status badge (~25% of avatar size)
	if status then
		local dotSize = math.max(8, math.floor(px * 0.25))
		local dot = Instance.new("Frame")
		dot.Name = "Status"
		dot.BorderSizePixel = 0
		dot.Size = UDim2.fromOffset(dotSize, dotSize)
		dot.AnchorPoint = Vector2.new(1, 1)
		dot.Position = UDim2.new(1, 1, 1, 1)
		dot.ZIndex = 2
		Util.corner(dot, 9999)
		Util.applyBg(dot, ctx.theme, PRESENCE_COLOR[status] or "colorNeutralForeground3")
		-- white ring around badge
		local ringStroke = Util.stroke(dot, { name = "BadgeRing", thickness = 2 })
		Util.applyStrokeColor(ringStroke, ctx.theme, "colorNeutralBackground1")
		dot.Parent = root
		self.StatusDot = dot
		self._status = status
	end

	root.Position = props.position or UDim2.fromOffset(0, 0)
	root.LayoutOrder = props.layoutOrder or 0
	root.Visible = props.visible ~= false
	root.ZIndex = props.zIndex or 1
	root.Parent = props.parent

	self.Instance = root
	self.Root = root
	self._px = px
	self._bgToken = if props.bg then props.bg else "colorPaletteBlueBackground2"

	local theme = self.Theme
	local function paint()
		Util.applyBg(root, theme, self._bgToken)
		if not props.imageId then
			Util.applyText(label, theme, props.initialsColor or "colorPaletteBlueForeground2")
		end
		if self.Ring then
			Util.applyStrokeColor(self.Ring, theme, "colorNeutralStroke2")
		end
		if self.StatusDot and self._status then
			Util.applyBg(self.StatusDot, theme, PRESENCE_COLOR[self._status] or "colorNeutralForeground3")
		end
	end
	paint()

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint()
	end))

	return self
end

function Avatar.Set(self: any, key: string, value: any)
	if key == "initials" and self.InitialsLabel then
		self.InitialsLabel.Text = value
	elseif key == "status" and self.StatusDot then
		self._status = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "layoutOrder" or key == "zIndex" or key == "position" then
		(self.Root :: any)[key] = value
	end
end

function Avatar.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Avatar
