-- Preserve each citation group through flextable's HTML/XML escaping.
-- Unlike matching @ in cell text, this leaves code and email addresses alone.
function Cite(cite)
	local source = pandoc.write(pandoc.Pandoc({ pandoc.Plain({ cite }) }), "markdown", { wrap_text = "none" })
	local hex = source:gsub(".", function(c) return string.format("%02x", c:byte()) end)
	return pandoc.Str("FTEXTRACITE" .. hex .. "ENDCITE")
end
