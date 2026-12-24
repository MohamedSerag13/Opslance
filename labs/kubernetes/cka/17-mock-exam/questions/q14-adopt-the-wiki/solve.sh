cd ~/q14
helm -n school-q14 install wiki ./wiki --take-ownership --force-conflicts --set replicas=2 --set page.title="Oak School"
