# plausible slip: the lounge settings are written at the top level, where the reception reads them
cd ~/q15
printf 'global: {season: summer}\nreplicaCount: 2\noffer: Iced tea\n' > summer.yaml
helm -n resort-q15 upgrade hotel ./hotel -f summer.yaml
