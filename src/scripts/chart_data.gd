## VOLTBEAT — hardcoded chart definitions.
##
## Each note is [time_seconds, lane (0-3)]. Lane 0 = D, 1 = F, 2 = J, 3 = K.
## Times are in seconds from song start.
class_name ChartData

const DEMO_BPM: float = 120.0
const DEMO_DURATION: float = 80.0

# 4 seconds lead-in so the player sees the first note approach, then a
# rolling 4-on-the-floor pattern at quarter notes (0.5s spacing) with
# occasional 8th-note bursts. Total ~76 active seconds.
const DEMO_CHART: Array[Array] = [
	[4.0, 0], [4.5, 2], [5.0, 1], [5.5, 3],
	[6.0, 0], [6.5, 1], [7.0, 2], [7.5, 3],
	[8.0, 0], [8.5, 1], [9.0, 2], [9.5, 3],
	[10.0, 1], [10.5, 2], [11.0, 0], [11.5, 3],
	[12.0, 0], [12.25, 1], [12.5, 2], [12.75, 3],
	[13.0, 2], [13.5, 1], [14.0, 0], [14.5, 3],
	[15.0, 0], [15.5, 2], [16.0, 1], [16.5, 3],
	[17.0, 0], [17.25, 2], [17.5, 0], [17.75, 2],
	[18.0, 1], [18.25, 3], [18.5, 1], [18.75, 3],
	[19.0, 0], [19.5, 1], [20.0, 2], [20.5, 3],
	[21.0, 3], [21.5, 2], [22.0, 1], [22.5, 0],
	[23.0, 0], [23.5, 1], [24.0, 2], [24.5, 3],
	[25.0, 1], [25.5, 2],
	[26.5, 0], [27.0, 3],
	[28.0, 0], [28.25, 1], [28.5, 2], [28.75, 3],
	[29.0, 2], [29.5, 1], [30.0, 3], [30.5, 0],
	[31.0, 0], [31.5, 2], [32.0, 1], [32.5, 3],
	[33.0, 0], [33.5, 3], [34.0, 1], [34.5, 2],
	[35.0, 0], [35.25, 1], [35.5, 2], [35.75, 3],
	[36.0, 0], [36.5, 1], [37.0, 2], [37.5, 3],
	[38.0, 3], [38.5, 2], [39.0, 1], [39.5, 0],
	[40.0, 0], [40.5, 2], [41.0, 1], [41.5, 3],
	[42.0, 1], [42.5, 0], [43.0, 2], [43.5, 3],
	[44.0, 0], [44.25, 1], [44.5, 2], [44.75, 3],
]


## Total notes in the named chart. Used for grade computation.
static func note_count(_chart_id: String) -> int:
	return DEMO_CHART.size()


## Total active duration in seconds.
static func duration(_chart_id: String) -> float:
	return DEMO_DURATION
