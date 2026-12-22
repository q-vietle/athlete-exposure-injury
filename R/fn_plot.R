# Shared plot settings: fixed colours, a quiet theme, one save function.

PAL <- list(blue = "#257de0", orange = "#f47230", aqua = "#00b894")
INK <- list(text = "#191919", muted = "#666666", axis = "#9c9c9c", grid = "#e3e3e3", soft = "#c4c4c4")

theme_report <- function(base_size = 10) {
  ggplot2::theme_minimal(base_size = base_size) +
    ggplot2::theme(
      text = ggplot2::element_text(colour = INK$text),
      plot.title = ggplot2::element_text(face = "bold", size = base_size + 1.5),
      plot.subtitle = ggplot2::element_text(colour = INK$muted, size = base_size - 0.5),
      plot.caption = ggplot2::element_text(colour = INK$muted, size = base_size - 1.5, hjust = 0),
      plot.title.position = "plot", plot.caption.position = "plot",
      axis.text = ggplot2::element_text(colour = INK$muted),
      axis.title = ggplot2::element_text(colour = INK$muted, size = base_size - 0.5),
      panel.grid.minor = ggplot2::element_blank(),
      panel.grid.major = ggplot2::element_line(colour = INK$grid, linewidth = 0.3),
      strip.text = ggplot2::element_text(face = "bold", hjust = 0, colour = INK$text),
      legend.title = ggplot2::element_text(colour = INK$muted, size = base_size - 1),
      legend.text = ggplot2::element_text(colour = INK$text),
      plot.margin = ggplot2::margin(10, 14, 8, 10)
    )
}

save_png <- function(plot, path, width, height, dpi = 200) {
  ggplot2::ggsave(path, plot, width = width, height = height, dpi = dpi, bg = "white")
  invisible(path)
}
