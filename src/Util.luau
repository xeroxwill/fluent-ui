--!strict
--[[
  Fluent2 Util — instance building, color application, layout, motion,
  popup placement and dismissal helpers shared by all components.
]]

local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Theme = require(script.Parent.Theme)

local Util = {}

export type Conns = { any }

---------------------------------------------------------------- instance --

-- Create an instance. `props` may include Parent (set last).
function Util.new(className: string, props: any?): Instance
	local inst = Instance.new(className)
	local parent: Instance? = nil
	if props then
		for k, v in pairs(props) do
			if k == "Parent" then
				parent = v
			elseif k ~= nil and v ~= nil then
				(inst :: any)[k] = v
			end
		end
	end
	-- default: no black border on frames/text
	local classOk = className == "Frame"
		or className == "TextLabel"
		or className == "TextButton"
		or className == "TextBox"
		or className == "ImageLabel"
		or className == "ScrollingFrame"
	if classOk and (props == nil or (props :: any).BorderSizePixel == nil) then
		(inst :: any).BorderSizePixel = 0
	end
	if parent then
		(inst :: any).Parent = parent
	end
	return inst
end

-- Disconnect a list of connections (tolerant of already-dead ones).
function Util.disconnectAll(conns: Conns)
	for _, c in ipairs(conns) do
		if typeof(c) == "table" and c.Disconnect ~= nil then
			pcall(function()
				(c :: any):Disconnect()
			end)
		elseif typeof(c) == "function" then
			pcall(c)
		end
	end
	table.clear(conns)
end

-- Track a connection in `conns` and return it.
function Util.track<T>(conns: Conns, signal: any, fn: (...any) -> ...any): T
	local conn = signal:Connect(fn)
	table.insert(conns, conn)
	return conn :: any
end

function Util.onClick(conns: Conns, inst: any, fn: (...any) -> ...any)
	return Util.track(conns, inst.MouseButton1Click, fn)
end

------------------------------------------------------------------ color --

-- Apply a theme color token as BackgroundColor3 + BackgroundTransparency.
function Util.applyBg(inst: any, theme: Theme, token: string)
	local col, alpha = theme:color(token)
	inst.BackgroundColor3 = col
	inst.BackgroundTransparency = 1 - alpha
end

function Util.applyText(inst: any, theme: Theme, token: string)
	local col, alpha = theme:color(token)
	inst.TextColor3 = col
	inst.TextTransparency = 1 - alpha
end

function Util.applyStrokeColor(stroke: any, theme: Theme, token: string)
	local col, alpha = theme:color(token)
	stroke.Color = col
	stroke.Transparency = 1 - alpha
end

--------------------------------------------------------------- geometry --

function Util.corner(parent: Instance, radius: number | UDim): UICorner
	local c = Instance.new("UICorner")
	if type(radius) == "number" then
		c.CornerRadius = UDim.new(0, radius)
	else
		c.CornerRadius = radius
	end
	c.Parent = parent
	return c
end

function Util.stroke(parent: Instance, opts: any?): UIStroke
	local s = Instance.new("UIStroke")
	s.Color = Color3.new(1, 1, 1)
	s.Thickness = 1
	s.Transparency = 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	if opts then
		if opts.color then
			s.Color = opts.color
		end
		if opts.thickness then
			s.Thickness = opts.thickness
		end
		if opts.transparency then
			s.Transparency = opts.transparency
		end
		if opts.name then
			s.Name = opts.name
		end
	end
	s.Parent = parent
	return s
end

-- Find a UIStroke by name (created via Util.stroke with opts.name).
function Util.findStroke(parent: Instance, name: string): UIStroke?
	for _, child in ipairs(parent:GetChildren()) do
		if child:IsA("UIStroke") and child.Name == name then
			return child
		end
	end
	return nil
end

-- UIPadding from px numbers (t, r, b, l)
function Util.padding(parent: Instance, t: number, r: number, b: number, l: number): UIPadding
	local p = Instance.new("UIPadding")
	p.PaddingTop = UDim.new(0, t)
	p.PaddingRight = UDim.new(0, r)
	p.PaddingBottom = UDim.new(0, b)
	p.PaddingLeft = UDim.new(0, l)
	p.Parent = parent
	return p
end

function Util.list(parent: Instance, opts: any?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.FillDirection = if opts and opts.direction == "horizontal" then Enum.FillDirection.Horizontal else Enum.FillDirection.Vertical
	if opts and opts.gap then
		l.Padding = UDim.new(0, opts.gap)
	end
	if opts and opts.alignX then
		l.HorizontalAlignment = opts.alignX
	end
	if opts and opts.alignY then
		l.VerticalAlignment = opts.alignY
	end
	l.Parent = parent
	return l
end

function Util.hlist(parent: Instance, gap: number?, alignY: Enum.VerticalAlignment?): UIListLayout
	return Util.list(parent, { direction = "horizontal", gap = gap or 0, alignY = alignY or Enum.VerticalAlignment.Center })
end

function Util.vlist(parent: Instance, gap: number?, alignX: Enum.HorizontalAlignment?): UIListLayout
	return Util.list(parent, { direction = "vertical", gap = gap or 0, alignX = alignX or Enum.HorizontalAlignment.Left })
end

------------------------------------------------------------------- text --

function Util.label(text: string, theme: Theme, typoName: string, colorToken: string?): TextLabel
	local typo = theme:typography(typoName)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.BorderSizePixel = 0
	l.Text = text
	l.Font = typo.font
	l.TextSize = typo.fontSize
	l.LineHeight = if typo.fontSize > 0 then typo.lineHeight / typo.fontSize else 1
	l.TextWrapped = true
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.TextYAlignment = Enum.TextYAlignment.Center
	Util.applyText(l, theme, colorToken or "colorNeutralForeground1")
	return l
end

function Util.applyTypography(label: any, theme: Theme, typoName: string)
	local typo = theme:typography(typoName)
	label.Font = typo.font
	label.TextSize = typo.fontSize
	label.LineHeight = if typo.fontSize > 0 then typo.lineHeight / typo.fontSize else 1
end

-- Approximate text width (TextService with graceful fallback).
function Util.textWidth(text: string, fontSize: number, font: Enum.Font): number
	local ok, size = pcall(function()
		return game:GetService("TextService"):GetTextSize(text, fontSize, font, Vector2.new(10000, 10000))
	end)
	if ok and size then
		return (size :: Vector2).X
	end
	return #text * fontSize * 0.55
end

----------------------------------------------------------------- motion --

function Util.tween(inst: any, goal: any, duration: number?, easingStyle: Enum.EasingStyle?, easingDirection: Enum.EasingDirection?): Tween
	local info = TweenInfo.new(
		duration or 0.15,
		easingStyle or Enum.EasingStyle.Quad,
		easingDirection or Enum.EasingDirection.Out
	)
	local t = TweenService:Create(inst, info, goal)
	t:Play()
	return t
end

-- Fluent motion: fast (150ms) hover transitions
function Util.tweenFast(inst: any, goal: any, theme: Theme?): Tween
	return Util.tween(inst, goal, if theme then theme:duration("durationFaster") / 2 + 0.05 else 0.1)
end

---------------------------------------------------------------- layout --

function Util.viewportSize(): Vector2
	local ok, size = pcall(function()
		return workspace.CurrentCamera.ViewportSize
	end)
	if ok and size then
		return size :: Vector2
	end
	return Vector2.new(1920, 1080)
end

-- Walk up to the ScreenGui containing `inst`, or nil.
function Util.findScreenGui(inst: Instance?): ScreenGui?
	local cur = inst
	while cur do
		if cur:IsA("ScreenGui") then
			return cur :: ScreenGui
		end
		cur = cur.Parent
	end
	return nil
end

-- Resolve the overlay layer used for popups:
-- ctx.overlay if provided, else a shared full-screen frame inside the
-- nearest ScreenGui (created on demand), else the inst's parent.
function Util.overlayFor(ctx: any?, inst: Instance?): Instance
	if ctx and ctx.overlay then
		return ctx.overlay
	end
	local gui = Util.findScreenGui(inst)
	if gui then
		local existing = gui:FindFirstChild("Fluent2Overlay")
		if existing then
			return existing
		end
		local ov = Instance.new("Frame")
		ov.Name = "Fluent2Overlay"
		ov.BackgroundTransparency = 1
		ov.BorderSizePixel = 0
		ov.Size = UDim2.fromScale(1, 1)
		ov.ZIndex = 1000
		ov.Parent = gui
		return ov
	end
	return inst :: Instance
end

export type PlaceOpts = {
	gap: number?, -- px between anchor edge and popup
	side: string?, -- "bottom" (default) | "top" | "left" | "right"
	align: string?, -- "start" | "center" | "end"  (along the cross axis)
}

-- Position `popup` (parented to `overlay`) near `anchor`.
function Util.placeNear(popup: Instance, anchor: Instance, overlay: Instance, opts: PlaceOpts?)
	opts = opts or {}
	local gap = opts.gap or 6
	local side = opts.side or "bottom"
	local align = opts.align or "start"

	local aPos = (anchor :: any).AbsolutePosition :: Vector2
	local aSize = (anchor :: any).AbsoluteSize :: Vector2
	local pSize = (popup :: any).AbsoluteSize :: Vector2
	local oPos = (overlay :: any).AbsolutePosition :: Vector2
	local view = Util.viewportSize()

	local x: number, y: number
	if side == "bottom" or side == "top" then
		y = if side == "bottom" then aPos.Y + aSize.Y + gap else aPos.Y - pSize.Y - gap
		if align == "center" then
			x = aPos.X + aSize.X / 2 - pSize.X / 2
		elseif align == "end" then
			x = aPos.X + aSize.X - pSize.X
		else
			x = aPos.X
		end
		-- flip vertically when out of room
		if side == "bottom" and y + pSize.Y > view.Y then
			y = aPos.Y - pSize.Y - gap
		elseif side == "top" and y < 0 then
			y = aPos.Y + aSize.Y + gap
		end
	else -- left / right
		x = if side == "right" then aPos.X + aSize.X + gap else aPos.X - pSize.X - gap
		y = aPos.Y
		if side == "right" and x + pSize.X > view.X then
			x = aPos.X - pSize.X - gap
		elseif side == "left" and x < 0 then
			x = aPos.X + aSize.X + gap
		end
	end
	-- clamp horizontally
	if x + pSize.X > view.X then
		x = math.max(0, view.X - pSize.X)
	end
	if x < 0 then
		x = 0
	end

	popup.Position = UDim2.fromOffset(math.round(x - oPos.X), math.round(y - oPos.Y))
end

-- Full-screen click-catcher + Escape handling that closes a popup.
-- Returns a connection-like object (Disconnect removes both).
function Util.addDismiss(conns: Conns, overlay: Instance, popup: Instance, onClose: () -> ())
	local catcher = Instance.new("Frame")
	catcher.Name = "DismissLayer"
	catcher.BackgroundTransparency = 1
	catcher.BorderSizePixel = 0
	catcher.Size = UDim2.fromScale(1, 1)
	catcher.ZIndex = (popup :: any).ZIndex - 1
	catcher.Active = true
	catcher.Parent = overlay

	local c1 = catcher.MouseButton1Click:Connect(function()
		onClose()
	end)
	local c2 = UserInputService.InputBegan:Connect(function(input: InputObject, gpe: boolean)
		if gpe and input.KeyCode == Enum.KeyCode.Escape then
			onClose()
		end
	end)
	local alive = true
	return {
		Disconnect = function()
			if not alive then
				return
			end
			alive = false
			pcall(function()
				c1:Disconnect()
			end)
			pcall(function()
				c2:Disconnect()
			end)
			pcall(function()
				catcher:Destroy()
			end)
		end,
	}
end

----------------------------------------------------- popup surface shell --

-- Build [wrapper > shadow?, surface] for menus/popovers/tooltips.
-- Returns wrapper, surface.
function Util.surface(parent: Instance, opts: any?): (Instance, Instance)
	local radius = if opts and opts.radius ~= nil then opts.radius else 4
	local bgToken = if opts and opts.bg then opts.bg else "colorNeutralBackground1"
	local strokeToken = if opts and opts.stroke then opts.stroke else "colorTransparentStroke"
	local theme: Theme = opts.theme or Theme.getDefault()
	local shadowLevel: string? = opts.shadow -- e.g. "shadow16"; nil = no shadow frame

	local wrap = Instance.new("Frame")
	wrap.Name = opts and opts.name or "Popup"
	wrap.BackgroundTransparency = 1
	wrap.BorderSizePixel = 0
	wrap.ClipsDescendants = false
	wrap.ZIndex = if opts and opts.zindex then opts.zindex else 10
	wrap.Parent = parent

	local shadow: Frame? = nil
	if shadowLevel then
		shadow = Instance.new("Frame")
		shadow.Name = "Shadow"
		shadow.BackgroundColor3 = Color3.new(0, 0, 0)
		local spec = theme:shadow(shadowLevel)
		local keyAlpha = tonumber(select(2, Theme.parseColor(spec.key))) or 0.14
		shadow.BackgroundTransparency = 1 - keyAlpha
		shadow.BorderSizePixel = 0
		shadow.ZIndex = wrap.ZIndex
		Util.corner(shadow, radius + 4)
		shadow.Parent = wrap
	end

	local surf = Instance.new("Frame")
	surf.Name = "Surface"
	Util.applyBg(surf, theme, bgToken)
	surf.BorderSizePixel = 0
	Util.corner(surf, radius)
	local stroke = Util.stroke(surf, { name = "PopupStroke" })
	Util.applyStrokeColor(stroke, theme, strokeToken)
	surf.ZIndex = wrap.ZIndex + 1
	surf.Parent = wrap

	-- keep wrapper/shadow sized to the surface (shadow expands a few px)
	local function sync()
		local size = (surf :: any).AbsoluteSize :: Vector2
		if shadow then
			local expand = 6
			shadow.Size = UDim2.fromOffset(size.X + expand * 2, size.Y + expand * 2)
			shadow.Position = UDim2.fromOffset(-expand, -expand + 2)
		end
		wrap.Size = UDim2.fromOffset(size.X, size.Y)
	end
	surf:GetPropertyChangedSignal("AbsoluteSize"):Connect(sync)
	pcall(sync)

	return wrap, surf
end

--------------------------------------------------------------- context --

-- Component context: { theme, overlay?, subscribe(fn)->conn }
function Util.makeCtx(props: any?): any
	props = props or {}
	local theme = props.theme
	if theme == nil then
		theme = Theme.getDefault()
	elseif type(theme) == "string" then
		theme = Theme.get(theme)
	end
	local subs: { () -> () } = {}
	local ctx = {
		theme = theme,
		overlay = props.overlay,
		subscribe = function(_self: any, fn: (Theme) -> ())
			table.insert(subs, fn)
			local alive = true
			return {
				Disconnect = function()
					if not alive then
						return
					end
					alive = false
					for i, f in ipairs(subs) do
						if f == fn then
							table.remove(subs, i)
							break
						end
					end
				end,
			}
		end,
		setTheme = function(self: any, newTheme: any)
			if type(newTheme) == "string" then
				newTheme = Theme.get(newTheme)
			end
			self.theme = newTheme
			for _, fn in ipairs(subs) do
				task.spawn(fn, newTheme)
			end
		end,
	}
	return ctx
end

return Util
