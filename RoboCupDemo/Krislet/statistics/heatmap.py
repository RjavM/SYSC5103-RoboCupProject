import matplotlib.pyplot as plt
from mplsoccer import Pitch
from scipy.ndimage import gaussian_filter

pitch = Pitch(pitch_type='skillcorner', pitch_length=105, pitch_width=68, pitch_color='grass', line_color='white', line_zorder=2)

fig, ax = pitch.draw(nrows = 2, ncols = 3, figsize=(6.6, 4.125))


def parse_logs():
  players = {}

  with open("../mas.log.1", "r") as mas_log:
    for line in mas_log:
      if "Timed Player position:" in line:
        player, coords = line.split("Timed Player position: ")
        player = player.strip().strip("[]")
        x, y, t = coords.split(",")

        if player not in players:
          players[player] = [] #initialize player list

        # add coords
        players[player].append((float(x), float(y), int(t)))

  return players

def draw_heatmap(ax, coords, title):
  x = []
  y = []
  t = []

  for coord_x, coord_Y, time in coords:
    x.append(coord_x)
    y.append(-coord_Y) #Robocup negative is up for y val
    t.append(time)

  if len(coords) > 0:
    bin_statistic = pitch.bin_statistic(x, y, statistic='count', bins=(25, 25))

  grid = bin_statistic['statistic']

  hot_areas = 0
  for r in grid:
    for point in r:
      if point > 0:
        hot_areas += 1

  total_coverage = (hot_areas / grid.size) * 100
  fromatted_coverage = f"{total_coverage:.2f}"
  ax.set_title(title + " Coverage: " + fromatted_coverage + "%")
  bin_statistic = pitch.bin_statistic(x, y, values=t, statistic='sum', bins=(25, 25))
  bin_statistic['statistic'] = gaussian_filter(bin_statistic['statistic'], 1)
  pitch.heatmap(bin_statistic, ax=ax, cmap='hot', edgecolors='none')


players = parse_logs();
combined_heatmaps = []


def calculate_time(coords):
  coords_with_time = []

  for i in range(len(coords)):
    x, y, curr_time = coords[i]
    time_elapsed = 0

    if i < len(coords) - 1:
      next_time = coords[i + 1][2]
      time_elapsed = (next_time - curr_time) * 0.1
    coords_with_time.append((x, y, time_elapsed))
  return coords_with_time


for i in range(5):
  player = "p" + str(i + 1)
  coords = players.get(player, [])
  coords = calculate_time(coords)

  #Loop through each pitch. There are 6 pitches total. One for each player, then the entire team combined
  row = i // 3
  col = i % 3
  draw_heatmap(ax[row][col], coords, player)
  for coord in coords:
    combined_heatmaps.append(coord)

draw_heatmap(ax[1][2], combined_heatmaps, "Combined Team Heatmap")

plt.subplots_adjust(hspace=0.5, wspace = 0.5)
plt.show()