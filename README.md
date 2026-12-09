# Fit

An iOS app that turns a target weight and date into a daily plan, then tracks your real progress using Apple Health data.


## Features
- Guided 5-step setup: plan, start/target weight, timeline
- Daily target weight on a decelerating curve (weekly drop slows from ~1.3 kg to ~0.7 kg), computed from your start/target weight and dates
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
