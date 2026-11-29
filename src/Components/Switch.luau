--!strict
--[[
  Fluent2 Switch — track 40x20 (medium) / 32x16 (small), thumb 18/14,
  circular, brand fill when checked.
]]

local Util = require(script.Parent.Parent.Util)
local Theme = require(script.Parent.Parent.Theme)

local Switch = {}
Switch.__index = Switch

local SIZE = {
	small = { w = 32, h = 16, thumb = 14, font = 12, pad = 6, travel = 16 - 14 + 2 },
	medium = { w = 40, h = 20, thumb = 18, font = 14, pad = 8, travel = 40 - 18 - 2 },
}

function Switch.new(props: any?): any
	props = props or {}
	local ctx = props.ctx or Util.makeCtx(props)
	local self = setmetatable({}, Switch)
	self.Props = props
	self.Ctx = ctx
	self.Theme = ctx.theme
	self._conns = {}

	local cfg = SIZE[props.size or "medium"] or SIZE.medium
	local checked: boolean = props.checked == true
	local disabled: boolean = props.disabled == true
	local labelText: string = props.label or ""

	-- root row
	local root = Instance.new("TextButton")
	root.Name = props.name or "Switch"
	root.Text = ""
	root.AutoButtonColor = false
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.AutomaticSize = Enum.AutomaticSize.X
	root.Size = UDim2.fromOffset(0, math.max(cfg.h, cfg.font + 12) + cfg.pad * 2 - 12)
	Util.hlist(root, 8, Enum.VerticalAlignment.Center)
	Util.padding(root, cfg.pad, cfg.pad, cfg.pad, cfg.pad)
	root.Parent = props.parent

	-- track
	local track = Instance.new("Frame")
	track.Name = "Track"
	track.Size = UDim2.fromOffset(cfg.w, cfg.h)
	track.BorderSizePixel = 0
	Util.corner(track, 10000)
	local trackStroke = Util.stroke(track, { name = "TrackStroke" })
	track.Parent = root

	-- thumb
	local thumb = Instance.new("Frame")
	thumb.Name = "Thumb"
	thumb.Size = UDim2.fromOffset(cfg.thumb, cfg.thumb)
	thumb.AnchorPoint = Vector2.new(0.5, 0.5)
	thumb.Position = UDim2.fromOffset(math.floor(cfg.h / 2), math.floor(cfg.h / 2))
	thumb.BorderSizePixel = 0
	Util.corner(thumb, 10000)
	thumb.Parent = track

	local labelInst = Instance.new("TextLabel")
	labelInst.Name = "Label"
	labelInst.BackgroundTransparency = 1
	labelInst.BorderSizePixel = 0
	labelInst.Text = labelText
	labelInst.TextWrapped = true
	labelInst.TextXAlignment = Enum.TextXAlignment.Left
	labelInst.AutomaticSize = Enum.AutomaticSize.X
	labelInst.Size = UDim2.new(0, 0, 1, 0)
	labelInst.Visible = labelText ~= ""
	labelInst.Parent = root

	self.Instance = root
	self.Root = root
	self.Track = track
	self.Thumb = thumb
	self.Label = labelInst
	self._checked = checked
	self._disabled = disabled
	self._cfg = cfg

	local theme = self.Theme
	local travel = cfg.travel

	local function paint(hover: boolean, pressed: boolean)
		local trackBg: Color3, trackAlpha: number, trackBorder: Color3, trackBorderAlpha: number, thumbCol: Color3, fgCol: Color3
		if disabled then
			if checked then
				trackBg, trackAlpha = theme:color("colorNeutralBackgroundDisabled")
				trackBorder, trackBorderAlpha = theme:color("colorTransparentStrokeDisabled")
			else
				trackBg, trackAlpha = theme:color("colorTransparentBackground")
				trackBorder, trackBorderAlpha = theme:color("colorNeutralStrokeDisabled")
			end
			thumbCol = theme:color("colorNeutralBackgroundDisabled")
			fgCol = theme:color("colorNeutralForegroundDisabled")
		elseif checked then
			if pressed then
				trackBg, trackAlpha = theme:color("colorCompoundBrandBackgroundPressed")
			elseif hover then
				trackBg, trackAlpha = theme:color("colorCompoundBrandBackgroundHover")
			else
				trackBg, trackAlpha = theme:color("colorCompoundBrandBackground")
			end
			trackBorder, trackBorderAlpha = theme:color("colorTransparentStrokeInteractive")
			thumbCol = theme:color("colorNeutralBackground1")
			fgCol = theme:color("colorNeutralForeground1")
		else
			trackBg, trackAlpha = theme:color("colorTransparentBackground")
			if pressed then
				trackBorder, trackBorderAlpha = theme:color("colorNeutralStrokeAccessiblePressed")
			elseif hover then
				trackBorder, trackBorderAlpha = theme:color("colorNeutralStrokeAccessibleHover")
			else
				trackBorder, trackBorderAlpha = theme:color("colorNeutralStrokeAccessible")
			end
			thumbCol = theme:color("colorNeutralBackground1")
			fgCol = theme:color("colorNeutralForeground1")
		end
		track.BackgroundColor3 = trackBg
		track.BackgroundTransparency = 1 - trackAlpha
		trackStroke.Color = trackBorder
		trackStroke.Transparency = 1 - trackBorderAlpha
		thumb.BackgroundColor3 = thumbCol
		-- animate thumb
		local targetX = if checked then math.floor(cfg.h / 2) + travel else math.floor(cfg.h / 2)
		Util.tween(thumb, { Position = UDim2.fromOffset(targetX, math.floor(cfg.h / 2)) }, 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		labelInst.TextColor3 = fgCol
		labelInst.Font = Theme.fontForWeight(400)
		labelInst.TextSize = cfg.font
		labelInst.LineHeight = 20 / cfg.font
	end
	paint(false, false)

	if not disabled then
		table.insert(self._conns, root.MouseEnter:Connect(function()
			paint(true, false)
		end))
		table.insert(self._conns, root.MouseLeave:Connect(function()
			paint(false, false)
		end))
		table.insert(self._conns, root.MouseButton1Down:Connect(function()
			paint(true, true)
		end))
		table.insert(self._conns, root.MouseButton1Up:Connect(function()
			paint(true, false)
		end))
		table.insert(self._conns, root.MouseButton1Click:Connect(function()
			self._checked = not self._checked
			paint(false, false)
			if props.onChange then
				(props.onChange :: any)(self._checked)
			end
		end))
	else
		root.Active = false
	end

	table.insert(self._conns, ctx:subscribe(function(newTheme: any)
		self.Theme = newTheme
		theme = newTheme
		paint(false, false)
	end))

	return self
end

function Switch.Set(self: any, key: string, value: any)
	if key == "checked" then
		self._checked = value
		self.Ctx:setTheme(self.Theme)
	elseif key == "label" then
		self.Label.Text = value
		self.Label.Visible = value ~= ""
	elseif key == "visible" then
		self.Root.Visible = value
	elseif key == "position" or key == "layoutOrder" or key == "zIndex" then
		(self.Root :: any)[key] = value
	end
end

function Switch.Destroy(self: any)
	Util.disconnectAll(self._conns)
	if self.Instance then
		self.Instance:Destroy()
	end
end

return Switch
