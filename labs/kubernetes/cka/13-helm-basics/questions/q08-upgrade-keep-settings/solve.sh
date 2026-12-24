helm -n museum-q08 get values kiosk -o yaml > /tmp/kiosk.yaml
helm -n museum-q08 upgrade kiosk exhibits/kiosk --version 2.0.0 -f /tmp/kiosk.yaml --set hours.closing=23:00
