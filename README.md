# Fit

An iOS app that turns a target weight and date into a daily plan, then tracks your real progress using Apple Health data.

**[Preview the app flow →](docs/index.html)** (illustrative mockup; enable GitHub Pages on `/docs` to view it online)

## Features
- Guided 5-step setup: plan, start/target weight, timeline
- Daily target weight and day counter derived from your plan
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
