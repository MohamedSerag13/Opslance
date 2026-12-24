kubectl -n results-q10 get networkpolicy allow-frontdesk -o yaml | sed 's/metadata.name: clinic$/metadata.name: clinic-q10/' | kubectl apply -f -
