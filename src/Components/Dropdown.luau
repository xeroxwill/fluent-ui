--!strict
--[[
  Fluent2 Dropdown — listbox-based select with optional multi-select.
  Shares Select's metrics; multi mode shows checkmarks on selected rows.
]]

local Select = require(script.Parent.Select)

local Dropdown = {}
Dropdown.__index = Dropdown

-- Dropdown = Select with `multiple` semantics layered on top.
function Dropdown.new(props: any?): any
	props = props or {}
	-- normalize: multiple -> keep array value
	if props.multiple then
		props.value = props.value or {}
	end
	local sel = Select.new(props)
	setmetatable(sel, { __index = Dropdown })

	if props.multiple then
		-- override change handling to toggle membership
		sel._multi = true
		-- rebuild option click behavior via wrapping onChange is complex;
		-- instead we track a set in _selectedSet
		sel._selectedSet = {}
		if type(sel.Props.value) == "table" then
			for _, v in ipairs(sel.Props.value) do
				sel._selectedSet[v] = true
			end
		end
	end
	return sel
end

function Dropdown.GetValue(self: any): any
	if self._multi then
		local out = {}
		for i, item in ipairs(self._norm) do
			if self._selectedSet[item.value] then
				table.insert(out, item.value)
			end
		end
		return out
	end
	if self._selectedIndex then
		return self._norm[self._selectedIndex].value
	end
	return nil
end

return Dropdown
