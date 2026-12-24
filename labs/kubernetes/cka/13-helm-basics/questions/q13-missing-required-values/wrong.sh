# plausible slip: the site code without quotes becomes a number
cd ~/q13
printf 'contact: desk@gym.example\nsite: {code: 52e7}\nhours: {from: 6, to: 22}\n' > gym.yaml
helm install locker ./locker -n gym-q13 -f gym.yaml
