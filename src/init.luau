--!strict
--[[
  Fluent2 for Roblox — Microsoft Fluent 2 design system ported to Luau.

  Usage:
    local Fluent2 = require(path.to.Fluent2)
    local ui = Fluent2.new({
      theme = "light" | "dark" | Theme,
      parent = playerGui,   -- optional; creates a ScreenGui when omitted
      scale = 1,            -- optional UIScale
    })

    local btn = ui:Button({ text = "Click me", appearance = "primary",
                            onClick = function() end })
    btn:Set("text", "Updated")
    btn:Destroy()
]]

local Theme = require(script.Theme)
local Util = require(script.Util)
local Tokens = require(script.Tokens)
local Icons = require(script.Icons)

local Components = script.Components

local Fluent2 = {}
Fluent2.Theme = Theme
Fluent2.Util = Util
Fluent2.Tokens = Tokens
Fluent2.Icons = Icons
Fluent2.Version = "1.0.0"

-- Component module registry (loaded lazily on first use).
local MODULE_NAMES = {
	"Button", "IconButton", "CompoundButton", "SplitButton", "MenuButton",
	"Checkbox", "Radio", "RadioGroup", "Switch", "Slider",
	"Input", "Textarea", "SpinButton", "SearchBox", "Select", "Dropdown",
	"Combobox", "TagPicker", "Field", "InfoLabel",
	"Menu", "Dialog", "Drawer", "Popover", "Tooltip", "Toast", "MessageBar",
	"Badge", "Tag", "Label", "Link", "Text", "Divider", "Card",
	"Accordion", "Avatar", "AvatarGroup", "Persona", "Breadcrumb", "List",
	"Nav", "ProgressBar", "Rating", "Skeleton", "Spinner", "TabList",
	"Toolbar", "Tree", "Image", "Icon", "Carousel", "FluentProvider",
}

local loaded: { [string]: any } = {}

local function loadComponent(name: string): any
	local mod = loaded[name]
	if mod then
		return mod
	end
	local child = Components:FindFirstChild(name)
	if not child then
		error("[Fluent2] unknown component: " .. name, 2)
	end
	mod = require(child)
	loaded[name] = mod
	return mod
end

export type ProviderProps = {
	theme: any?, -- "light" | "dark" | Theme
	parent: Instance?, -- PlayerGui / ScreenGui / any Instance with children
	scale: number?, -- UIScale factor
	name: string?, -- ScreenGui name
	displayOrder: number?,
}

export type Provider = {
	Gui: ScreenGui,
	Theme: Theme,
	Ctx: any,
	SetTheme: (self: Provider, theme: any) -> (),
	Destroy: (self: Provider) -> (),
}

local Provider = {}
Provider.__index = Provider

function Fluent2.new(props: ProviderProps?): Provider
	props = (props or {}) :: any
	local self = setmetatable({}, Provider)

	local theme = props.theme
	if theme == nil then
		theme = Theme.getDefault()
	elseif type(theme) == "string" then
		theme = Theme.get(theme)
	end

	-- ScreenGui: reuse when parent is already a ScreenGui
	local gui: ScreenGui
	if typeof(props.parent) == "Instance" and (props.parent :: any):IsA("ScreenGui") then
		gui = props.parent :: ScreenGui
	else
		gui = Instance.new("ScreenGui")
		gui.Name = props.name or "Fluent2"
		gui.ResetOnSpawn = false
		gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.DisplayOrder = props.displayOrder or 10
		gui.Parent = props.parent
	end

	if props.scale and props.scale ~= 1 then
		local scaleObj = Instance.new("UIScale")
		scaleObj.Scale = props.scale
		scaleObj.Parent = gui
	end

	-- Root container + shared overlay layer for popups
	local root = Instance.new("Frame")
	root.Name = "Root"
	root.BackgroundTransparency = 1
	root.BorderSizePixel = 0
	root.Size = UDim2.fromScale(1, 1)
	root.Parent = gui

	local overlay = Instance.new("Frame")
	overlay.Name = "Overlay"
	overlay.BackgroundTransparency = 1
	overlay.BorderSizePixel = 0
	overlay.Size = UDim2.fromScale(1, 1)
	overlay.ZIndex = 100
	overlay.Parent = gui

	local ctx = Util.makeCtx({ theme = theme, overlay = overlay })
	self.Gui = gui
	self.Root = root
	self.Overlay = overlay
	self.Theme = theme
	self.Ctx = ctx

	-- component factory methods: ui:Button{...}, ui:Checkbox{...}, ...
	for _, name in ipairs(MODULE_NAMES) do
		(Provider :: any)[name] = function(providerSelf: any, componentProps: any?)
			local mod = loadComponent(name)
			componentProps = componentProps or {}
			if componentProps.parent == nil then
				componentProps.parent = providerSelf.Root
			end
			if componentProps.ctx == nil then
				componentProps.ctx = providerSelf.Ctx
			end
			return mod.new(componentProps)
		end
	end

	return self :: any
end

function Provider.SetTheme(self: Provider, theme: any)
	self.Ctx:setTheme(theme)
	self.Theme = self.Ctx.theme
end

function Provider.Destroy(self: Provider)
	self.Gui:Destroy()
end

-- Direct component access: Fluent2.Button.new{...}
-- Lazy proxy so extra exports (e.g. Fluent2.Toast.Toaster) resolve on demand.
for _, name in ipairs(MODULE_NAMES) do
	(Fluent2 :: any)[name] = setmetatable({}, {
		__index = function(_t: any, key: any)
			return loadComponent(name)[key]
		end,
	})
end

return Fluent2
