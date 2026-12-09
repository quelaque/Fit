# Fit

An iOS app that turns a target weight and date into a daily plan, then tracks your real progress using Apple Health data.


## Screenshots

| Home | Progress | Settings |
|---|---|---|
| <img src="docs/screenshots/home.webp" width="250"> | <img src="docs/screenshots/progress.webp" width="250"> | <img src="docs/screenshots/settings.webp" width="250"> |

## Features
- Guided 5-step setup: plan, start/target weight, timeline
- Three plan shapes: Balanced (straight line), Fast Start (more early, a bit less later), Super Fast (most of the loss up front) — targets computed from your start/target weight and dates
- Dashboard with today's target, plan progress and a per-day schedule
- Progress chart comparing plan vs. actual weight
- Weight data read from Apple Health (HealthKit)
- Editable goals in Settings

## Tech
Swift · SwiftUI · HealthKit · Swift Charts

## Project structure
- `Fit/FitApp.swift` — app entry point
- `Fit/Preview Content/Views` — Welcome, Initial setup, Content, Settings, Graph views
- `Fit/Preview Content/Data` — HealthKit manager, data store, plan calculations

## Run
Open `Fit.xcodeproj` in Xcode and run on an iOS simulator or device (HealthKit data requires a device for real values).
