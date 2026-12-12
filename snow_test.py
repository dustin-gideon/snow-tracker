import os
import sys
import requests

headers = {"User-Agent": "SnowshoeLearningScript/1.0"}
webhook_url = os.getenv("DISCORD_WEBHOOK_URL")

resorts = {
    "Snowshoe Mountain, WV": (38.4119, -79.9963),
    "Sugar Mountain, NC": (36.1315, -81.8687),
    "Beech Mountain, NC": (36.1954, -81.8781),
}

for resort_name, (lat, lon) in resorts.items():
    point_url = f"https://api.weather.gov/points/{lat},{lon}"
    point = requests.get(point_url, headers=headers, timeout=15).json()
    grid_url = point["properties"]["forecastGridData"]

    # Fetch the gridpoint JSON once (contains both snowfall and temperature)
    forecast = requests.get(grid_url, headers=headers, timeout=15).json()
    props = forecast["properties"]

    # 1. Loop through snowfall blocks (millimeters -> inches)
    snow_blocks = props["snowfallAmount"]["values"]
    total_inches = 0.0
    for block in snow_blocks:
        mm = block["value"] or 0
        total_inches += mm / 25.4

    # 2. Loop through temperature blocks (Celsius -> Fahrenheit)
    temp_blocks = props["temperature"]["values"]
    temps_f = []
    for block in temp_blocks:
        if block["value"] is not None:
            temp_f = (block["value"] * 9 / 5) + 32
            temps_f.append(temp_f)

    high_f = round(max(temps_f), 1)
    low_f = round(min(temps_f), 1)

    # Simulate a cold powder storm at Snowshoe when running with --test
    if "--test" in sys.argv and "Snowshoe" in resort_name:
        total_inches = 8.5
        high_f = 24.0
        low_f = 12.0

    total_inches = round(total_inches, 2)
    stays_freezing = high_f <= 32.0

    print(f"--- {resort_name} ---")
    print(f"7-day snow total: {total_inches} inches")
    print(f"7-day temp range: {low_f}°F to {high_f}°F (Stays <= 32°F: {stays_freezing})")

    # 3. Alert only when BOTH snow >= 6" AND temperatures stay <= 32°F
    if total_inches >= 6.0 and stays_freezing:
        alert_msg = (
            f"POWDER ALERT: {total_inches}\" of cold, dry snow incoming at {resort_name}! "
            f"(Temps {low_f}°F to {high_f}°F)"
        )
        print(alert_msg)
        if webhook_url:
            requests.post(webhook_url, json={"content": alert_msg}, timeout=10)
            print("Sent alert to Discord!")
    elif total_inches >= 6.0:
        print(f"Heads up: {total_inches}\" forecasted, but highs reach {high_f}°F (wet/slushy risk).")
    else:
        print("Status: Below 6.0 inches.")
    print()
