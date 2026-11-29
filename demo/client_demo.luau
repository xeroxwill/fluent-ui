--[[
	Fluent2 demo — place a LocalScript in StarterPlayerScripts (or StarterGui)
	and require the Fluent2 ModuleScript.

	Shows: theme toggle, buttons, inputs, selection controls, feedback,
	overlays, and navigation.
]]

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Fluent2 = require(ReplicatedStorage:WaitForChild("Fluent2"))

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

--------------------------------------------------------------- provider --
local ui = Fluent2.new({
	theme = "light",
	parent = playerGui,
	name = "Fluent2Demo",
	displayOrder = 10,
})

local root = ui.Root

-- Page container: vertical stack with padding
local page = Instance.new("Frame")
page.Name = "Page"
page.BackgroundTransparency = 1
page.Size = UDim2.fromScale(1, 1)
page.Parent = root

local layout = Instance.new("UIListLayout")
layout.FillDirection = Enum.FillDirection.Vertical
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Padding = UDim.new(0, 12)
layout.HorizontalAlignment = Enum.HorizontalAlignment.Center
layout.VerticalAlignment = Enum.VerticalAlignment.Top
layout.Parent = page

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 24)
pad.PaddingLeft = UDim.new(0, 24)
pad.PaddingRight = UDim.new(0, 24)
pad.Parent = page

local order = 0
local function nextOrder()
	order += 1
	return order
end

----------------------------------------------------------- header row --
local header = Instance.new("Frame")
header.BackgroundTransparency = 1
header.AutomaticSize = Enum.AutomaticSize.Y
header.Size = UDim2.new(1, 0, 0, 0)
header.LayoutOrder = nextOrder()
header.Parent = page

local hlist = Instance.new("UIListLayout")
hlist.FillDirection = Enum.FillDirection.Horizontal
hlist.SortOrder = Enum.SortOrder.LayoutOrder
hlist.Padding = UDim.new(0, 12)
hlist.VerticalAlignment = Enum.VerticalAlignment.Center
hlist.Parent = header

local title = ui:Text({
	text = "Fluent 2 for Roblox",
	variant = "title1",
	parent = header,
	layoutOrder = 1,
})

local themeBtn = ui:Button({
	text = "Switch to dark",
	appearance = "secondary",
	size = "small",
	parent = header,
	layoutOrder = 2,
	onClick = function()
		local nextTheme = if ui.Theme.Mode == "light" then "dark" else "light"
		ui:SetTheme(nextTheme)
		themeBtn:Set("text", if nextTheme == "light" then "Switch to dark" else "Switch to light")
	end,
})

--------------------------------------------------------------- section --
local function section(name)
	local lbl = ui:Label({
		text = string.upper(name),
		parent = page,
		layoutOrder = nextOrder(),
	})
	lbl.Instance.Size = UDim2.new(1, 0, 0, 24)
	lbl.Instance.TextXAlignment = Enum.TextXAlignment.Left
	return lbl
end

local function row()
	local f = Instance.new("Frame")
	f.BackgroundTransparency = 1
	f.AutomaticSize = Enum.AutomaticSize.Y
	f.Size = UDim2.new(1, 0, 0, 0)
	f.LayoutOrder = nextOrder()
	f.Parent = page
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Padding = UDim.new(0, 12)
	l.VerticalAlignment = Enum.VerticalAlignment.Center
	l.Parent = f
	return f
end

------------------------------------------------------------- buttons --
section("Buttons")
do
	local r = row()
	ui:Button({ text = "Primary", appearance = "primary", parent = r, layoutOrder = 1, onClick = function() print("primary") end })
	ui:Button({ text = "Secondary", appearance = "secondary", parent = r, layoutOrder = 2 })
	ui:Button({ text = "Outline", appearance = "outline", parent = r, layoutOrder = 3 })
	ui:Button({ text = "Subtle", appearance = "subtle", parent = r, layoutOrder = 4 })
	ui:Button({ text = "With icon", appearance = "primary", icon = "check", parent = r, layoutOrder = 5 })
	ui:IconButton({ icon = "close", parent = r, layoutOrder = 6, onClick = function() print("close") end })
	ui:CompoundButton({ text = "Compound", description = "Two-line button", parent = r, layoutOrder = 7 })
end

-------------------------------------------------------------- inputs --
section("Inputs")
do
	local r = row()
	ui:Input({ placeholder = "Email address", width = 240, parent = r, layoutOrder = 1 })
	ui:SearchBox({ placeholder = "Search…", width = 200, parent = r, layoutOrder = 2 })
	ui:SpinButton({ value = 3, min = 0, max = 10, width = 120, parent = r, layoutOrder = 3 })
	ui:Textarea({ placeholder = "Message…", width = 260, height = 80, parent = r, layoutOrder = 4 })
end

section("Selection")
do
	local r = row()
	local cb = ui:Checkbox({ label = "Checkbox", checked = true, parent = r, layoutOrder = 1 })
	ui:Radio({ label = "Radio", checked = true, parent = r, layoutOrder = 2 })
	ui:Switch({ label = "Switch", value = true, parent = r, layoutOrder = 3 })
	ui:Slider({ min = 0, max = 100, value = 40, width = 200, parent = r, layoutOrder = 4 })
	ui:Rating({ value = 3, interactive = true, parent = r, layoutOrder = 5, onChange = function(v) print("rating", v) end })
	cb:Set("checked", false)
end

section("Select / Combobox")
do
	local r = row()
	ui:Select({
		items = { "React", "Vue", "Svelte", "Solid" },
		placeholder = "Pick a framework",
		width = 220,
		parent = r,
		layoutOrder = 1,
		onChange = function(v) print("selected", v) end,
	})
	ui:Combobox({
		items = { "Alice", "Bob", "Carol" },
		placeholder = "Type a name…",
		width = 220,
		parent = r,
		layoutOrder = 2,
	})
	ui:TagPicker({
		suggestions = { "design", "tokens", "components", "theme" },
		placeholder = "Add tag…",
		width = 260,
		parent = r,
		layoutOrder = 3,
	})
end

------------------------------------------------------------- feedback --
section("Feedback")
do
	local r = row()
	ui:Badge({ text = "New", color = "brand", parent = r, layoutOrder = 1 })
	ui:Badge({ text = "Success", color = "success", parent = r, layoutOrder = 2 })
	ui:Badge({ text = "Danger", color = "danger", parent = r, layoutOrder = 3 })
	ui:Tag({ text = "Removable", dismissible = true, parent = r, layoutOrder = 4 })
	ui:ProgressBar({ value = 0.65, width = 180, parent = r, layoutOrder = 5 })
	ui:Spinner({ size = 24, parent = r, layoutOrder = 6 })
end

do
	local r = row()
	ui:MessageBar({ intent = "info", content = "This is an informational message.", width = 360, parent = r, layoutOrder = 1 })
end

do
	local r = row()
	ui:MessageBar({ intent = "success", content = "Changes saved successfully.", width = 360, parent = r, layoutOrder = 1 })
	ui:MessageBar({ intent = "warning", content = "Disk space is running low.", width = 360, parent = r, layoutOrder = 2 })
end

--------------------------------------------------------------- cards --
section("Cards")
do
	local r = row()
	local card = ui:Card({ appearance = "elevated", size = "medium", width = 240, parent = r, layoutOrder = 1 })
	ui:Text({ text = "Elevated card", variant = "subtitle1", parent = card.Root, layoutOrder = 1 })
	ui:Text({ text = "Cards group related content with Fluent elevation tokens.", variant = "body2", parent = card.Root, layoutOrder = 2 })
	card.Root.AutomaticSize = Enum.AutomaticSize.Y

	local flat = ui:Card({ appearance = "flat", size = "medium", width = 240, parent = r, layoutOrder = 2 })
	ui:Text({ text = "Flat card", variant = "subtitle1", parent = flat.Root, layoutOrder = 1 })
	flat.Root.AutomaticSize = Enum.AutomaticSize.Y
end

------------------------------------------------------------- overlays --
section("Overlays")
do
	local r = row()

	local menuBtn = ui:Button({ text = "Open menu", parent = r, layoutOrder = 1 })
	ui:Menu({
		anchor = menuBtn.Instance,
		items = {
			{ text = "New file", icon = "add", onClick = function() print("new") end },
			{ text = "Open…", icon = "folder", onClick = function() print("open") end },
			{ divider = true },
			{ text = "Settings", icon = "settings" },
			{ text = "Disabled item", disabled = true },
		},
	})

	ui:Button({
		text = "Open dialog",
		appearance = "primary",
		parent = r,
		layoutOrder = 2,
		onClick = function()
			local dialog = ui:Dialog({
				title = "Confirm action",
				content = "Fluent 2 dialogs use the overlay layer and surface tokens.",
				footer = "Escape or backdrop click closes (in Roblox: dismiss layer).",
				actions = {
					{ text = "Cancel", appearance = "secondary" },
					{ text = "Confirm", appearance = "primary", onClick = function() print("confirmed") end },
				},
			})
			dialog:Open()
		end,
	})

	ui:Button({
		text = "Open drawer",
		parent = r,
		layoutOrder = 3,
		onClick = function()
			local drawer = ui:Drawer({
				title = "Details",
				bodyText = "Side sheet panel with backdrop — slides from the right.",
				side = "right",
			})
			drawer:Open()
		end,
	})

	ui:Button({
		text = "Show toast",
		appearance = "subtle",
		parent = r,
		layoutOrder = 4,
		onClick = function()
			local ToastMod = Fluent2.Toast
			if not ui._toaster then
				ui._toaster = ToastMod.Toaster.new({ ctx = ui.Ctx, position = "bottom-end" })
			end
			ui._toaster:Show({
				intent = "success",
				title = "Saved",
				description = "Your changes have been written to the cloud.",
				actionText = "Undo",
				onAction = function() print("undo") end,
			})
		end,
	})

	-- Tooltip on the toast button's sibling: attach to "Open drawer"
	-- (Tooltip is hover-driven; works with MouseEnter in Roblox)
end

----------------------------------------------------------- navigation --
section("Navigation")
do
	local r = row()

	local tabs = ui:TabList({
		tabs = {
			{ key = "overview", label = "Overview" },
			{ key = "analytics", label = "Analytics" },
			{ key = "reports", label = "Reports" },
			{ key = "settings", label = "Settings", disabled = true },
		},
		selected = "overview",
		parent = r,
		layoutOrder = 1,
		onSelect = function(key) print("tab", key) end,
	})

	ui:Breadcrumb({
		items = { "Home", "Projects", "Fluent Demo" },
		parent = r,
		layoutOrder = 2,
	})
end

do
	local r = row()

	local nav = ui:Nav({
		width = 220,
		parent = r,
		layoutOrder = 1,
		categories = {
			{
				header = "Menu",
				items = {
					{ icon = "home", text = "Home", selected = true },
					{ icon = "check", text = "Tasks" },
					{ icon = "person", text = "People" },
				},
			},
			{
				header = "Pinned",
				items = {
					{ icon = "folder", text = "Design system" },
				},
			},
		},
		onSelect = function(item) print("nav", item.text) end,
	})

	local list = ui:List({
		width = 280,
		parent = r,
		layoutOrder = 2,
		items = {
			{ header = "Recent" },
			{ text = "Tokens.luau", subtext = "Edited 2h ago", icon = "document", chevron = true, onClick = function() print("open tokens") end },
			{ text = "Button.luau", subtext = "Edited 5h ago", icon = "document", chevron = true },
			{ divider = true },
			{ text = "Archive", icon = "folder" },
		},
	})
end

-------------------------------------------------------------- display --
section("Display")
do
	local r = row()
	ui:Avatar({ name = "Ada Lovelace", size = "large", status = "available", parent = r, layoutOrder = 1 })
	ui:AvatarGroup({
		people = {
			{ name = "Grace Hopper" },
			{ name = "Alan Turing" },
			{ name = "Katherine Johnson" },
			{ name = "Edsger Dijkstra" },
			{ name = "Barbara Liskov" },
		},
		max = 3,
		size = "large",
		parent = r,
		layoutOrder = 2,
	})
	ui:Persona({
		name = "Grace Hopper",
		secondary = "Rear Admiral, USN",
		size = "large",
		parent = r,
		layoutOrder = 3,
	})
	ui:Icon({ name = "star", size = 28, parent = r, layoutOrder = 4 })
	ui:Skeleton({ shape = "text", lines = 2, width = 160, parent = r, layoutOrder = 5 })
end

---------------------------------------------------------------- note --
local note = ui:Text({
	text = "Fluent2 demo — toggle theme in the header. All components use design tokens only.",
	variant = "caption",
	parent = page,
	layoutOrder = nextOrder(),
})
note:Set("color", "colorNeutralForeground3")

print("[Fluent2 demo] ready — theme:", ui.Theme.Mode)
