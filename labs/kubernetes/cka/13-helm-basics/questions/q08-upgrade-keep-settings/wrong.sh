# plausible slip: one new value is passed, so Helm drops all the old ones
helm -n museum-q08 upgrade kiosk exhibits/kiosk --version 2.0.0 --set hours.closing=23:00
