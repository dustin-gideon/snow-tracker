# Snow Tracker (NWS API Watcher)

A lightweight Python automation script running on Linux Mint via `cron` that monitors National Weather Service (`api.weather.gov`) gridded forecasts for Snowshoe Mountain (WV), Sugar Mountain (NC), and Beech Mountain (NC).

## How It Works
- Queries the NWS `/points` and `forecastGridData` endpoints for raw JSON data.
- Converts snowfall (mm to inches) and temperature (Celsius to Fahrenheit) across a 7-day rolling forecast.
- Sends a Discord webhook alert when a resort forecasts 6+ inches of snow with temperatures staying at or below 32°F.

## Setup
1. Copy `.env.example` to `.env` and add your Discord webhook URL.
2. Install requests: `sudo apt install -y python3-requests`
3. Run a simulated storm check: `python3 snow_test.py --test`
