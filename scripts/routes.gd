extends RefCounted

const COURSES := [
	{
		"gold": 15.6, "silver": 19.4, "radius": 7.4,
		"points": [
			Vector3(0, 12, 8), Vector3(0, 12, -36), Vector3(8, 15, -81),
			Vector3(21, 21, -125), Vector3(30, 20, -170), Vector3(22, 15, -215),
			Vector3(6, 20, -262), Vector3(-10, 27, -308), Vector3(-24, 23, -353),
			Vector3(-16, 15, -402), Vector3(4, 12, -452), Vector3(11, 16, -498),
			Vector3(5, 15, -549),
		],
		"hazards": [], "sparks": [3, 7, 10],
	},
	{
		"gold": 17.5, "silver": 22.1, "radius": 6.8,
		"points": [
			Vector3(0, 12, 8), Vector3(1, 14, -42), Vector3(-12, 21, -89),
			Vector3(-31, 29, -135), Vector3(-44, 31, -181), Vector3(-33, 22, -225),
			Vector3(-10, 12, -270), Vector3(13, 17, -318), Vector3(35, 27, -365),
			Vector3(47, 35, -411), Vector3(33, 28, -455), Vector3(10, 17, -504),
			Vector3(-12, 11, -554), Vector3(-24, 18, -608),
		],
		"hazards": [4, 8, 11], "sparks": [2, 6, 10],
	},
	{
		"gold": 18.6, "silver": 24.0, "radius": 6.2,
		"points": [
			Vector3(0, 12, 8), Vector3(12, 18, -43), Vector3(33, 28, -93),
			Vector3(47, 36, -145), Vector3(33, 35, -194), Vector3(9, 24, -245),
			Vector3(-15, 13, -296), Vector3(-40, 18, -347), Vector3(-50, 34, -398),
			Vector3(-31, 38, -449), Vector3(-5, 28, -500), Vector3(20, 16, -554),
			Vector3(42, 13, -604), Vector3(27, 24, -660),
		],
		"hazards": [2, 4, 7, 9, 12], "sparks": [3, 6, 10, 12],
	},
]
