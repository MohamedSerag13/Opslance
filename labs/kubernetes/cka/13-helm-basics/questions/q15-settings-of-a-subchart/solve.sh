cd ~/q15
printf 'global: {season: summer}\nlounge: {replicaCount: 2, offer: Iced tea}\n' > summer.yaml
helm -n resort-q15 upgrade hotel ./hotel -f summer.yaml
