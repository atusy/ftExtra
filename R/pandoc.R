meta <- function(key, val) {
  sprintf("--metadata=%s:%s", key, val)
}

lua <- function(...) {
  c("--lua-filter", system.file("lua", ..., package = "ftExtra"))
}

lua_filters <- function(.sep = "\n\n") {
  if (!rmarkdown::pandoc_available("2")) {
    return(NULL)
  }

  c(
    lua("smart.lua"),
    lua("inline-code.lua"),
    lua("horizontal-rule.lua"),
    if (rmarkdown::pandoc_available("2.7.3")) {
      c(
        lua("math.lua"),
        meta("pandoc-path", rmarkdown::pandoc_exec()),
        if (!rmarkdown::pandoc_available("2.10")) {
          meta("temporary-directory", tempdir())
        }
      )
    },
    if (rmarkdown::pandoc_available("2.2.3")) {
      c(lua("blocks-to-inlines.lua"), meta("sep_blocks", .sep))
    }
  )
}

# Only defer when the matching filter will run on the enclosing document.
document_citations <- function() {
  if (!isTRUE(getOption("knitr.in.progress"))) {
    return(FALSE)
  }
  args <- knitr::opts_knit$get("rmarkdown.pandoc.args")
  filter <- lua("document-citations.lua")[[2L]]
  if (!any(args %in% c(filter, paste0("--lua-filter=", filter)))) {
    return(FALSE)
  }
  if (!rmarkdown::pandoc_available("3.0")) {
    stop("Document citations require Pandoc 3 or later")
  }
  knitr::is_html_output() || knitr::pandoc_to("docx")
}
