--!strict
-- Fluent2 RadioGroup — group container (delegates to Radio module).
local Radio = require(script.Parent.Radio)

return {
	new = Radio.Group.new,
}
