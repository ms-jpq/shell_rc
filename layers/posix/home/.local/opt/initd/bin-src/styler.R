#!/usr/bin/env -S -- Rscript

tmp <- paste(tempfile(), "r", sep = ".")

tryCatch({
  writeLines(readLines(file("stdin")), con = tmp)
  invisible(capture.output(styler::style_file(c(tmp))))
  lines_out <- readLines(tmp)
  writeLines(readLines(tmp))
}, finally = {
  invisible(file.remove(tmp))
})
