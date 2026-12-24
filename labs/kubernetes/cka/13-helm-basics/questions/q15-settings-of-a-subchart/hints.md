## Direction
The chart and its subchart use some equal names for their settings. Helm needs to know which of the two you mean.

## Resource
Values below the name of a subchart go to that subchart. There is one special section that every chart in the release can read.

## Near-solution
In `summer.yaml`, put `replicaCount` and `offer` below `lounge:`, and `season` below `global:`. Then upgrade the release from the chart folder with this file.
