library(shiny)
library(bslib)
library(ggplot2)
library(readr)
library(dplyr)
library(lubridate)
library(thematic)
library(DT)

# Enable thematic for auto-theming of plots
thematic_shiny()

# Load and process data
load_data <- function() {
  # Define column types to ensure correct parsing
  # Columns: Date, Location, Large Sockeye, Cum Sockeye, Coho, Cum Coho, Pink, Cum Pink, Chum, Cum Chum, Chinook, Cum Chinook, Steelhead, Cum Steelhead
  # Note: The TSV has repeated "Cumulative Index" headers. read_tsv will rename them automatically.
  
  col_names <- c("Date", "Location", "Sockeye_Daily", "Sockeye_Cum", 
                 "Coho_Daily", "Coho_Cum", "Pink_Daily", "Pink_Cum", 
                 "Chum_Daily", "Chum_Cum", "Chinook_Daily", "Chinook_Cum", 
                 "Steelhead_Daily", "Steelhead_Cum")
  
  # Read 2023
  d23 <- read_tsv("data/tyee_2023.tsv", col_names = col_names, skip = 1, show_col_types = FALSE)
  d23$Year <- 2023
  
  # Read 2024
  d24 <- read_tsv("data/tyee_2024.tsv", col_names = col_names, skip = 1, show_col_types = FALSE)
  d24$Year <- 2024
  
  # Read 2025
  d25 <- read_tsv("data/tyee_2025.tsv", col_names = col_names, skip = 1, show_col_types = FALSE)
  d25$Year <- 2025
  
  # Combine
  df <- bind_rows(d23, d24, d25)
  
  # Parse Date
  # Date format is "Jun 10 2023".
  df <- df %>%
    mutate(
      ParsedDate = mdy(Date),
      # Create a common date for plotting (using year 2000 for all)
      PlotDate = as.Date(format(ParsedDate, "2000-%m-%d")), 
      Year = as.factor(Year)
    )
  
  return(df)
}

data <- load_data()

# Custom Theme
# Skeena River vibes: Deep blues, Forest greens, Salmon colors
tyee_theme <- bs_theme(
  version = 5,
  bg = "#F4F7F6",     # Light misty background
  fg = "#2C3E50",     # Dark slate text
  primary = "#2980B9", # River blue
  secondary = "#27AE60", # Forest green
  success = "#E67E22", # Salmon/orange (Sockeye)
  base_font = font_google("Inter"),
  heading_font = font_google("Montserrat")
)

# UI
ui <- page_sidebar(
  theme = tyee_theme,
  title = "Tyee Test Fishery Visualization",
  sidebar = sidebar(
    title = "Controls",
    checkboxGroupInput("years", "Select Years to Compare:",
                       choices = c("2023", "2024", "2025"),
                       selected = c("2023", "2024", "2025")),
    selectInput("metric", "Metric:",
                choices = c("Daily Sockeye Index" = "Sockeye_Daily", 
                            "Cumulative Sockeye Index" = "Sockeye_Cum",
                            "Daily Chinook Index" = "Chinook_Daily",
                            "Daily Steelhead Index" = "Steelhead_Daily")),
    hr(),
    helpText("Data source: DFO Tyee Test Fishery (Skeena River)."),
    img(src = "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcSqHh5qZt9rXw7y5l8e2a3c4d5e6f7g8h9i0j&s", width = "100%") # Placeholder salmon image if available
  ),
  
  card(
    full_screen = TRUE,
    card_header("Sockeye Returns Comparison"),
    plotOutput("mainPlot", height = "500px")
  ),
  
  card(
    card_header("Data Table"),
    DT::dataTableOutput("table")
  )
)

# Server
server <- function(input, output) {
  
  filtered_data <- reactive({
    data %>%
      filter(Year %in% input$years)
  })
  
  output$mainPlot <- renderPlot({
    req(filtered_data())
    
    # Dynamic label
    y_label <- switch(input$metric,
                      "Sockeye_Daily" = "Daily Sockeye Index",
                      "Sockeye_Cum" = "Cumulative Sockeye Index",
                      "Chinook_Daily" = "Daily Chinook Index",
                      "Steelhead_Daily" = "Daily Steelhead Index")
    
    # Colors for years
    year_colors <- c("2023" = "#95A5A6", "2024" = "#3498DB", "2025" = "#E74C3C")
    
    ggplot(filtered_data(), aes(x = PlotDate, y = .data[[input$metric]], color = Year, group = Year)) +
      geom_line(size = 1.2, alpha = 0.8) +
      geom_point(size = 2, alpha = 0.6) +
      scale_color_manual(values = year_colors) +
      scale_x_date(date_labels = "%b %d", date_breaks = "2 weeks") +
      labs(title = paste(y_label, "- Comparison"),
           subtitle = "Skeena River Tyee Test Fishery",
           x = "Date (Month/Day)",
           y = "Index Value") +
      theme_minimal(base_size = 16) +
      theme(
        legend.position = "top",
        plot.title = element_text(face = "bold", color = "#2C3E50"),
        axis.text = element_text(color = "#34495E"),
        panel.grid.minor = element_blank()
      )
  })
  
  output$table <- DT::renderDataTable({
    filtered_data() %>%
      mutate(Date = as.character(format(ParsedDate, "%b %d"))) %>%
      select(Date, Year, Sockeye_Daily, Sockeye_Cum, Chinook_Daily, Steelhead_Daily)
  }, options = list(pageLength = 10))
}

shinyApp(ui = ui, server = server)
