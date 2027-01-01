test_with_pandoc("numbered table citations follow the surrounding document", {
  skip_if_not(rmarkdown::pandoc_available("3.0"))
  withr::local_dir(withr::local_tempdir())
  writeLines(c(
    '<style xmlns="http://purl.org/net/xbiblio/csl" version="1.0" class="in-text">',
    '<info><title>Numbered</title><id>urn:ftExtra:test</id>',
    '<updated>2026-01-01T00:00:00Z</updated></info>',
    '<citation><layout prefix="(" suffix=")" delimiter=",">',
    '<text variable="citation-number"/></layout></citation>',
    '<bibliography><layout><text variable="title"/></layout></bibliography>',
    '</style>'
  ), "numbered.csl")
  writeLines(c(
    "@book{a, title={FirstTitle}, year={2020}}",
    "@book{b, title={SecondTitle}, year={2021}}",
    "@book{c, title={ThirdTitle}, year={2022}}"
  ), "refs.bib")
  writeLines(c(
    "---", "title: Citations", "bibliography: refs.bib", "csl: numbered.csl", "---", "",
    "Opening @a", "",
    "```{r, echo=FALSE}",
    "tab <- function(x) ftExtra::colformat_md(",
    "  flextable::flextable(data.frame(x = x)), .defer_citations = TRUE)",
    'tab(c("New @b", "Repeated @a", "Literal `@c`"))',
    "```", "", "Later @c", "",
    "```{r, echo=FALSE}", 'tab(c("Again @b", "Group [@a; @c]"))', "```"
  ), "example.Rmd")

  filter <- lua("document-citations.lua")
  for (format in list(
    rmarkdown::html_document(theme = NULL, self_contained = FALSE, pandoc_args = filter),
    rmarkdown::word_document(pandoc_args = filter)
  )) {
    output <- rmarkdown::render("example.Rmd", output_format = format, quiet = TRUE)
    if (grepl("[.]docx$", output)) {
      output <- utils::unzip(output, files = "word/document.xml")
    }
    text <- paste(readLines(output, warn = FALSE), collapse = "")
    text <- gsub("<[^>]+>", "", text)
    for (label in c(
      "Opening (1)", "New (2)", "Repeated (1)", "Literal @c",
      "Later (3)", "Again (2)", "Group (1,3)"
    )) {
      expect_true(grepl(label, text, fixed = TRUE), info = label)
    }
    expect_equal(stringr::str_count(text, "FirstTitle"), 1L)
    expect_false(grepl("FTEXTRACITE", text))
  }
})
