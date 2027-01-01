-- Flextable writes raw HTML or OpenXML. Put each table's citations alongside
-- it temporarily so citeproc sees them at the right point in the document.
local marker = "FTEXTRACITE([0-9a-f]+)ENDCITE"
local pending = "ftExtra-pending-citations"

function Pandoc(doc)
	local found = false
	local function expand(block)
		if block.format ~= "html" and block.format ~= "openxml" then return end
		local citations = {}
		for hex in block.text:gmatch(marker) do
			local source = hex:gsub("..", function(pair) return string.char(tonumber(pair, 16)) end)
			local para = pandoc.read(source, "markdown").blocks[1]
			local cite = para and para.content and para.content[1]
			if not cite or cite.t ~= "Cite" then error("Invalid ftExtra citation") end
			table.insert(citations, pandoc.Span({ cite }))
		end
		if #citations > 0 then
			found = true
			return pandoc.Div({ block, pandoc.Plain(citations) }, { class = pending })
		end
	end

	doc = doc:walk({ RawBlock = expand })
	if not found then return doc end
	doc = pandoc.utils.citeproc(doc)

	local function restore(div)
		if not div.classes:includes(pending) then return end
		local block, paragraph = div.content[1], div.content[2]
		if not block or block.t ~= "RawBlock" or not block.text:match(marker) then return end
		local index = 0
		block.text = block.text:gsub(marker, function()
			index = index + 1
			local value = pandoc.utils.stringify(paragraph.content[index])
			return value:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")
		end)
		return block
	end

	-- R Markdown appends --citeproc. Don't number the same citations again.
	doc.meta.nocite = nil
	return doc:walk({ Div = restore, Cite = function(c) return c.content end })
end
