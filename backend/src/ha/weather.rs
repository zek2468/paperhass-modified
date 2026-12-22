//! Format Home Assistant weather forecasts for classic dashboard cards.

use chrono::{DateTime, Duration, Utc};
use chrono_tz::Tz;
use serde_json::{json, Value};

pub fn forecast(
    hourly: Option<&Value>,
    daily: Option<&Value>,
    entity: &str,
    tz: Tz,
    unit: &str,
    now: DateTime<Utc>,
) -> Value {
    let mut hours: Vec<_> = hourly
        .and_then(|r| r["response"][entity]["forecast"].as_array())
        .into_iter()
        .flatten()
        .filter_map(|f| {
            let date = DateTime::parse_from_rfc3339(f["datetime"].as_str()?).ok()?;
            if date + Duration::hours(1) <= now {
                return None;
            }
            Some((date, f))
        })
        .collect();
    hours.sort_by_key(|(date, _)| *date);
    let hours: Vec<Value> = hours
        .into_iter()
        .take(7)
        .map(|(date, f)| {
            json!({
                "time": date.with_timezone(&tz).format("%-I:%M %p").to_string(),
                "condition": f["condition"].as_str().unwrap_or(""),
                "temperature": f["temperature"],
            })
        })
        .collect();
    let today = now.with_timezone(&tz).date_naive();
    let today_forecast = daily
        .and_then(|r| r["response"][entity]["forecast"].as_array())
        .into_iter()
        .flatten()
        .find(|f| {
            f["datetime"]
                .as_str()
                .and_then(|s| DateTime::parse_from_rfc3339(s).ok())
                .is_some_and(|d| d.with_timezone(&tz).date_naive() == today)
        });
    json!({
        "hourly": hours,
        "high": today_forecast.map(|f| &f["temperature"]),
        "low": today_forecast.map(|f| &f["templow"]),
        "unit": unit,
        "error": if hourly.and_then(|r| r["response"][entity]["forecast"].as_array()).is_none() {
            "Hourly forecast unavailable"
        } else { "" },
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use chrono::TimeZone;

    #[test]
    fn formats_local_hours_and_todays_high_and_low() {
        let now = Utc.with_ymd_and_hms(2026, 12, 7, 22, 30, 0).unwrap();
        let hourly = json!({"response": {"weather.home": {"forecast": [
            {"datetime": "2026-12-07T21:00:00Z", "temperature": 42, "condition": "rainy"},
            {"datetime": "2026-12-07T23:00:00Z", "temperature": 45, "condition": "clear-night"},
            {"datetime": "2026-12-07T22:00:00Z", "temperature": 46, "condition": "sunny"},
            {"datetime": "invalid"}
        ]}}});
        let daily = json!({"response": {"weather.home": {"forecast": [
            {"datetime": "2026-12-07T17:00:00Z", "temperature": 56, "templow": 45},
            {"datetime": "2026-12-08T17:00:00Z", "temperature": 60, "templow": 40}
        ]}}});
        let result = forecast(
            Some(&hourly),
            Some(&daily),
            "weather.home",
            chrono_tz::America::New_York,
            "°F",
            now,
        );
        assert_eq!(result["hourly"].as_array().unwrap().len(), 2);
        assert_eq!(result["hourly"][0]["time"], "5:00 PM");
        assert_eq!(result["hourly"][0]["condition"], "sunny");
        assert_eq!(result["hourly"][1]["temperature"], 45);
        assert_eq!(result["high"], 56);
        assert_eq!(result["low"], 45);
        assert_eq!(result["unit"], "°F");
    }

    #[test]
    fn unavailable_forecast_keeps_current_conditions_usable() {
        let result = forecast(None, None, "weather.home", chrono_tz::UTC, "°C", Utc::now());
        assert_eq!(result["hourly"], json!([]));
        assert_eq!(result["error"], "Hourly forecast unavailable");
        assert!(result["high"].is_null());
    }
}
